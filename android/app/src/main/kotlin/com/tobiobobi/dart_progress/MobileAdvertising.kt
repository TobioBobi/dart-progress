package com.tobiobobi.dart_progress

import android.app.Activity
import com.google.android.gms.ads.AdError
import com.google.android.gms.ads.FullScreenContentCallback
import com.google.android.ump.ConsentInformation
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Owns SDK state. No game, photo or backup data crosses the channel. */
class MobileAdvertising internal constructor(private val sdk: AdvertisingSdk) {
    constructor(activity: Activity) : this(AndroidAdvertisingSdk(activity))

    private companion object {
        const val DEVICE_STORAGE_PURPOSE = 1
        const val GOOGLE_VENDOR_ID = 755
        const val MAX_AD_AGE_MS = 50 * 60 * 1000L
    }
    private var allowed = false
    private var generation = 0
    private var initialized = false
    private var loading = false
    private var ad: LoadedInterstitial? = null
    private var loadedAt = 0L
    private var closed = false

    private fun technicalPermission(): Boolean = sdk.unitId.isNotBlank() && !closed && sdk.online &&
        (sdk.testConsent || sdk.canRequestAds)

    private fun affirmativeConsent(): Boolean {
        if (sdk.testConsent) return true
        if (sdk.consentStatus == ConsentInformation.ConsentStatus.NOT_REQUIRED) return !optionsRequired()
        // UMP can permit limited ads after a user rejects every optional purpose.
        // Require affirmative consent for device storage and Google as a vendor.
        if (sdk.consentStatus != ConsentInformation.ConsentStatus.OBTAINED) return false
        val purposes = sdk.purposes
        val vendors = sdk.vendors
        return purposes.getOrNull(DEVICE_STORAGE_PURPOSE - 1) == '1' && vendors.getOrNull(GOOGLE_VENDOR_ID - 1) == '1'
    }

    private fun hasConsent() = runCatching { technicalPermission() && affirmativeConsent() }.getOrDefault(false)

    private fun canAdvertise() = allowed && hasConsent()

    private fun optionsRequired() = sdk.unitId.isNotBlank() && !sdk.testConsent &&
        sdk.privacyOptionsRequired

    private fun clear() {
        generation++
        allowed = false
        ad = null
        loading = false
    }

    fun close() {
        closed = true
        clear()
    }

    private fun finishConsent(token: Int, result: MethodChannel.Result, success: Boolean) {
        val current = token == generation && !closed && success
        val technical = current && runCatching { technicalPermission() }.getOrDefault(false)
        val affirmative = technical && runCatching { affirmativeConsent() }.getOrDefault(false)
        if (token == generation) allowed = technical && affirmative
        if (!success) {
            result.error("unavailable", "Consent unavailable", null)
            return
        }
        result.success(mapOf(
            "canRequestAds" to technical,
            "affirmative" to affirmative
        ))
    }

    private fun refresh(result: MethodChannel.Result, privacy: Boolean) {
        clear()
        val token = generation
        if (sdk.unitId.isBlank() || closed || !sdk.online || sdk.testConsent) {
            finishConsent(token, result, sdk.testConsent && sdk.online)
            return
        }
        if (privacy && optionsRequired()) {
            sdk.showPrivacyOptions { success ->
                finishConsent(token, result, success)
            }
        } else {
            sdk.requestConsentUpdate { success ->
                if (!success || token != generation || closed) {
                    finishConsent(token, result, false)
                } else {
                    sdk.showConsentForm { success ->
                        finishConsent(token, result, success)
                    }
                }
            }
        }
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "refresh" -> refresh(result, false)
                "privacyOptions" -> refresh(result, true)
                "initialize" -> {
                    if (!canAdvertise()) {
                        result.error("unavailable", "Advertising not permitted", null)
                    } else if (initialized) {
                        result.success(null)
                    } else {
                        sdk.initialize {
                            initialized = true
                            result.success(null)
                        }
                    }
                }
                "load" -> {
                    if (initialized && canAdvertise() && ad == null && !loading) {
                        val token = generation
                        loading = true
                        sdk.load { value ->
                            if (token == generation) {
                                loading = false
                                if (value != null && canAdvertise()) {
                                    ad = value
                                    loadedAt = sdk.elapsedRealtime
                                }
                            }
                        }
                    }
                    result.success(null)
                }
                "show" -> {
                    val available = ad
                    ad = null
                    if (available != null && canAdvertise() && sdk.hasWindowFocus &&
                        sdk.elapsedRealtime - loadedAt < MAX_AD_AGE_MS) {
                        available.show(object : FullScreenContentCallback() {
                            override fun onAdShowedFullScreenContent() {
                                result.success(true)
                            }
                            override fun onAdFailedToShowFullScreenContent(error: AdError) {
                                result.success(false)
                            }
                        })
                    } else {
                        result.success(false)
                    }
                }
                "clear" -> { clear(); result.success(null) }
                else -> result.notImplemented()
            }
        } catch (_: Exception) {
            clear()
            result.error("unavailable", "Advertising unavailable", null)
        }
    }
}
