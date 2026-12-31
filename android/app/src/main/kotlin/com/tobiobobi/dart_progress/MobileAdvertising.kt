package com.tobiobobi.dart_progress

import android.app.Activity
import android.content.Context
import android.content.pm.ApplicationInfo
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.SystemClock
import com.google.android.gms.ads.AdError
import com.google.android.gms.ads.AdRequest
import com.google.android.gms.ads.FullScreenContentCallback
import com.google.android.gms.ads.LoadAdError
import com.google.android.gms.ads.MobileAds
import com.google.android.gms.ads.interstitial.InterstitialAd
import com.google.android.gms.ads.interstitial.InterstitialAdLoadCallback
import com.google.android.ump.ConsentInformation
import com.google.android.ump.ConsentRequestParameters
import com.google.android.ump.UserMessagingPlatform
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Owns SDK state. No game, photo or backup data crosses the channel. */
class MobileAdvertising(private val activity: Activity) {
    private companion object {
        const val DEVICE_STORAGE_PURPOSE = 1
        const val GOOGLE_VENDOR_ID = 755
        const val MAX_AD_AGE_MS = 50 * 60 * 1000L
    }
    private val unitId = activity.getString(R.string.admob_interstitial_id)
    private val testConsent = activity.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0 &&
        activity.resources.getBoolean(R.bool.admob_test_consent)
    private val consent by lazy { UserMessagingPlatform.getConsentInformation(activity) }
    private val preferences by lazy {
        activity.getSharedPreferences("${activity.packageName}_preferences", Context.MODE_PRIVATE)
    }
    private var allowed = false
    private var generation = 0
    private var initialized = false
    private var loading = false
    private var ad: InterstitialAd? = null
    private var loadedAt = 0L
    private var closed = false

    private fun online(): Boolean {
        val manager = activity.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val capabilities = manager.getNetworkCapabilities(manager.activeNetwork) ?: return false
        return capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
    }

    private fun technicalPermission(): Boolean = unitId.isNotBlank() && !closed && online() &&
        (testConsent || consent.canRequestAds())

    private fun affirmativeConsent(): Boolean {
        if (testConsent) return true
        if (consent.consentStatus == ConsentInformation.ConsentStatus.NOT_REQUIRED) return !optionsRequired()
        // UMP can permit limited ads after a user rejects every optional purpose.
        // Require affirmative consent for device storage and Google as a vendor.
        if (consent.consentStatus != ConsentInformation.ConsentStatus.OBTAINED) return false
        val purposes = preferences.getString("IABTCF_PurposeConsents", "").orEmpty()
        val vendors = preferences.getString("IABTCF_VendorConsents", "").orEmpty()
        return purposes.getOrNull(DEVICE_STORAGE_PURPOSE - 1) == '1' && vendors.getOrNull(GOOGLE_VENDOR_ID - 1) == '1'
    }

    private fun hasConsent() = runCatching { technicalPermission() && affirmativeConsent() }.getOrDefault(false)

    private fun canAdvertise() = allowed && hasConsent()

    private fun optionsRequired() = unitId.isNotBlank() && !testConsent &&
        consent.privacyOptionsRequirementStatus == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED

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
        if (unitId.isBlank() || closed || !online() || testConsent) {
            finishConsent(token, result, testConsent && online())
            return
        }
        if (privacy && optionsRequired()) {
            UserMessagingPlatform.showPrivacyOptionsForm(activity) { error ->
                finishConsent(token, result, error == null)
            }
        } else {
            consent.requestConsentInfoUpdate(activity, ConsentRequestParameters.Builder().build(), {
                if (token != generation || closed) {
                    finishConsent(token, result, false)
                } else {
                    UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity) { error ->
                        finishConsent(token, result, error == null)
                    }
                }
            }, {
                finishConsent(token, result, false)
            })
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
                        MobileAds.initialize(activity) {
                            initialized = true
                            result.success(null)
                        }
                    }
                }
                "load" -> {
                    if (initialized && canAdvertise() && ad == null && !loading) {
                        val token = generation
                        loading = true
                        InterstitialAd.load(activity, unitId, AdRequest.Builder().build(), object : InterstitialAdLoadCallback() {
                            override fun onAdLoaded(value: InterstitialAd) {
                                if (token != generation) return
                                loading = false
                                if (canAdvertise()) {
                                    ad = value
                                    loadedAt = SystemClock.elapsedRealtime()
                                }
                            }
                            override fun onAdFailedToLoad(error: LoadAdError) {
                                if (token == generation) loading = false
                            }
                        })
                    }
                    result.success(null)
                }
                "show" -> {
                    val available = ad
                    ad = null
                    if (available != null && canAdvertise() && activity.hasWindowFocus() &&
                        SystemClock.elapsedRealtime() - loadedAt < MAX_AD_AGE_MS) {
                        available.fullScreenContentCallback = object : FullScreenContentCallback() {
                            override fun onAdShowedFullScreenContent() {
                                result.success(true)
                            }
                            override fun onAdFailedToShowFullScreenContent(error: AdError) {
                                result.success(false)
                            }
                        }
                        available.show(activity)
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
