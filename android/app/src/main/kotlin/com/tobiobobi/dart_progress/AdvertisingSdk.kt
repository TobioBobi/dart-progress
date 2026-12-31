package com.tobiobobi.dart_progress

import android.app.Activity
import android.content.Context
import android.content.pm.ApplicationInfo
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.SystemClock
import com.google.android.gms.ads.AdRequest
import com.google.android.gms.ads.FullScreenContentCallback
import com.google.android.gms.ads.LoadAdError
import com.google.android.gms.ads.MobileAds
import com.google.android.gms.ads.interstitial.InterstitialAd
import com.google.android.gms.ads.interstitial.InterstitialAdLoadCallback
import com.google.android.ump.ConsentInformation
import com.google.android.ump.ConsentRequestParameters
import com.google.android.ump.UserMessagingPlatform

internal interface LoadedInterstitial {
    fun show(callback: FullScreenContentCallback)
}

/** Android and provider calls used by the advertising method channel. */
internal interface AdvertisingSdk {
    val unitId: String
    val testConsent: Boolean
    val online: Boolean
    val canRequestAds: Boolean
    val consentStatus: Int
    val privacyOptionsRequired: Boolean
    val purposes: String
    val vendors: String
    val hasWindowFocus: Boolean
    val elapsedRealtime: Long
    fun requestConsentUpdate(done: (Boolean) -> Unit)
    fun showConsentForm(done: (Boolean) -> Unit)
    fun showPrivacyOptions(done: (Boolean) -> Unit)
    fun initialize(done: () -> Unit)
    fun load(done: (LoadedInterstitial?) -> Unit)
}

internal class AndroidAdvertisingSdk(private val activity: Activity) : AdvertisingSdk {
    override val unitId = activity.getString(R.string.admob_interstitial_id)
    override val testConsent = activity.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0 &&
        activity.resources.getBoolean(R.bool.admob_test_consent)
    private val consent by lazy { UserMessagingPlatform.getConsentInformation(activity) }
    private val preferences by lazy {
        activity.getSharedPreferences("${activity.packageName}_preferences", Context.MODE_PRIVATE)
    }
    override val online: Boolean
        get() {
            val manager = activity.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val capabilities = manager.getNetworkCapabilities(manager.activeNetwork) ?: return false
            return capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
        }
    override val canRequestAds get() = consent.canRequestAds()
    override val consentStatus get() = consent.consentStatus
    override val privacyOptionsRequired get() =
        consent.privacyOptionsRequirementStatus == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED
    override val purposes get() = preferences.getString("IABTCF_PurposeConsents", "").orEmpty()
    override val vendors get() = preferences.getString("IABTCF_VendorConsents", "").orEmpty()
    override val hasWindowFocus get() = activity.hasWindowFocus()
    override val elapsedRealtime get() = SystemClock.elapsedRealtime()

    override fun requestConsentUpdate(done: (Boolean) -> Unit) {
        consent.requestConsentInfoUpdate(activity, ConsentRequestParameters.Builder().build(), { done(true) }, { done(false) })
    }
    override fun showConsentForm(done: (Boolean) -> Unit) {
        UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity) { error -> done(error == null) }
    }
    override fun showPrivacyOptions(done: (Boolean) -> Unit) {
        UserMessagingPlatform.showPrivacyOptionsForm(activity) { error -> done(error == null) }
    }
    override fun initialize(done: () -> Unit) {
        MobileAds.initialize(activity) { done() }
    }
    override fun load(done: (LoadedInterstitial?) -> Unit) {
        InterstitialAd.load(activity, unitId, AdRequest.Builder().build(), object : InterstitialAdLoadCallback() {
            override fun onAdLoaded(value: InterstitialAd) {
                done(object : LoadedInterstitial {
                    override fun show(callback: FullScreenContentCallback) {
                        value.fullScreenContentCallback = callback
                        value.show(activity)
                    }
                })
            }
            override fun onAdFailedToLoad(error: LoadAdError) { done(null) }
        })
    }
}
