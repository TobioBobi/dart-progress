package com.tobiobobi.dart_progress

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Handler
import android.os.Looper
import com.android.billingclient.api.*
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Owns the Google Play billing session for the activity. No game data crosses this boundary. */
class PlayPremium(private val activity: MainActivity, private val channel: MethodChannel) : PurchasesUpdatedListener {
    private val cache = activity.getSharedPreferences("premium", Context.MODE_PRIVATE)
    private val client = BillingClient.newBuilder(activity.applicationContext)
        .setListener(this)
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
        .enableAutoServiceReconnection()
        .build()
    private data class PurchaseRequest(val product: String, val result: MethodChannel.Result)
    private var purchase: PurchaseRequest? = null
    private val handler = Handler(Looper.getMainLooper())

    fun onResume() {
        val request = purchase ?: return
        // The Play activity has returned. Normally its callback arrives immediately;
        // if it does not, unblock the UI and reconcile ownership with the store.
        handler.postDelayed({
            if (purchase === request) {
                purchase = null
                request.result.success("completed")
            }
        }, 2000)
    }

    private fun online(): Boolean {
        val manager = activity.getSystemService(ConnectivityManager::class.java)
        return manager.getNetworkCapabilities(manager.activeNetwork)
            ?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        val product = call.argument<String>("product")
        if (product.isNullOrBlank()) {
            result.error("unavailable", "Missing product ID", null)
            return
        }
        when (call.method) {
            "readCache" -> result.success(cache.getBoolean(product, false))
            "writeCache" -> {
                val confirmed = call.argument<Boolean>("confirmed")
                if (confirmed == null || !cache.edit().putBoolean(product, confirmed).commit()) {
                    result.error("cache", "Entitlement cache could not be written", null)
                } else result.success(null)
            }
            "query", "price", "buy" -> connect(result) {
                when (call.method) {
                    "query" -> query(product, result)
                    "price" -> offer(product, result) { _, offer -> result.success(offer?.formattedPrice) }
                    "buy" -> buy(product, result)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun fail(result: MethodChannel.Result) =
        result.error("store_unavailable", "Google Play unavailable", null)

    private fun connect(result: MethodChannel.Result, action: () -> Unit) {
        if (!online()) {
            fail(result)
        } else if (client.isReady) {
            action()
        } else {
            client.startConnection(object : BillingClientStateListener {
                private var setupFinished = false
                override fun onBillingSetupFinished(response: BillingResult) = activity.runOnUiThread {
                    if (setupFinished) return@runOnUiThread
                    setupFinished = true
                    if (response.responseCode == BillingClient.BillingResponseCode.OK && online()) action()
                    else fail(result)
                }
                override fun onBillingServiceDisconnected() = activity.runOnUiThread {
                    if (!setupFinished) {
                        setupFinished = true
                        fail(result)
                    }
                }
            })
        }
    }

    private fun query(product: String, result: MethodChannel.Result) {
        val params = QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build()
        client.queryPurchasesAsync(params) { response, purchases ->
            activity.runOnUiThread {
                if (response.responseCode != BillingClient.BillingResponseCode.OK || !online()) {
                    fail(result)
                    return@runOnUiThread
                }
                val matching = purchases.filter { product in it.products }
                val finished = matching.firstOrNull { it.purchaseState == Purchase.PurchaseState.PURCHASED }
                when {
                    finished != null -> acknowledge(finished, result)
                    matching.any { it.purchaseState == Purchase.PurchaseState.PENDING } -> result.success("pending")
                    matching.isEmpty() -> result.success("none")
                    else -> fail(result)
                }
            }
        }
    }

    private fun acknowledge(finished: Purchase, result: MethodChannel.Result) {
        if (finished.isAcknowledged) {
            result.success("confirmed")
            return
        }
        val params = AcknowledgePurchaseParams.newBuilder().setPurchaseToken(finished.purchaseToken).build()
        client.acknowledgePurchase(params) { response ->
            activity.runOnUiThread {
                if (response.responseCode == BillingClient.BillingResponseCode.OK) result.success("confirmed")
                else fail(result)
            }
        }
    }

    private fun offer(product: String, result: MethodChannel.Result,
                      action: (ProductDetails?, ProductDetails.OneTimePurchaseOfferDetails?) -> Unit) {
        val request = QueryProductDetailsParams.Product.newBuilder()
            .setProductId(product).setProductType(BillingClient.ProductType.INAPP).build()
        val params = QueryProductDetailsParams.newBuilder().setProductList(listOf(request)).build()
        client.queryProductDetailsAsync(params) { response, details ->
            activity.runOnUiThread {
                if (response.responseCode != BillingClient.BillingResponseCode.OK || !online()) {
                    fail(result)
                } else {
                    val item = details.productDetailsList.firstOrNull { it.productId == product }
                    // The Play Console configures a single permanent, non-consumable buy option.
                    action(item, item?.oneTimePurchaseOfferDetails)
                }
            }
        }
    }

    private fun buy(product: String, result: MethodChannel.Result) {
        if (purchase != null) {
            fail(result)
            return
        }
        offer(product, result) { details, offer ->
            if (details == null || offer == null) {
                result.success("unavailable")
                return@offer
            }
            val item = BillingFlowParams.ProductDetailsParams.newBuilder()
                .setProductDetails(details)
                .apply { offer.offerToken?.let { setOfferToken(it) } }
                .build()
            val params = BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(item)).build()
            purchase = PurchaseRequest(product, result)
            val response = client.launchBillingFlow(activity, params)
            if (response.responseCode != BillingClient.BillingResponseCode.OK) finishPurchase(response, null)
        }
    }

    override fun onPurchasesUpdated(response: BillingResult, purchases: List<Purchase>?) {
        activity.runOnUiThread { finishPurchase(response, purchases) }
    }

    private fun finishPurchase(response: BillingResult, purchases: List<Purchase>?) {
        val request = purchase
        if (request == null) {
            if (response.responseCode == BillingClient.BillingResponseCode.OK) channel.invokeMethod("purchaseUpdated", null)
            return
        }
        val (product, result) = request
        purchase = null
        when (response.responseCode) {
            BillingClient.BillingResponseCode.OK -> {
                val matching = purchases.orEmpty().filter { product in it.products }
                when {
                    matching.any { it.purchaseState == Purchase.PurchaseState.PURCHASED } -> result.success("completed")
                    matching.any { it.purchaseState == Purchase.PurchaseState.PENDING } -> result.success("pending")
                    else -> fail(result)
                }
            }
            BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED -> result.success("completed")
            BillingClient.BillingResponseCode.USER_CANCELED -> result.success("cancelled")
            BillingClient.BillingResponseCode.ITEM_UNAVAILABLE -> result.success("unavailable")
            else -> fail(result)
        }
    }

    fun close() {
        handler.removeCallbacksAndMessages(null)
        purchase?.result?.let(::fail)
        purchase = null
        client.endConnection()
    }
}
