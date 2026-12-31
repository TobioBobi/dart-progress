package com.tobiobobi.dart_progress

import com.google.android.gms.ads.AdError
import com.google.android.gms.ads.FullScreenContentCallback
import com.google.android.ump.ConsentInformation
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.junit.Assert.*
import org.junit.Test

class MobileAdvertisingTest {
    private data class ChannelError(val code: String)

    private class Reply : MethodChannel.Result {
        val responses = mutableListOf<Any?>()
        override fun success(result: Any?) { responses.add(result) }
        override fun error(code: String, message: String?, details: Any?) { responses.add(ChannelError(code)) }
        override fun notImplemented() { error("notImplemented", null, null) }
    }

    private class FakeAd : LoadedInterstitial {
        var callback: FullScreenContentCallback? = null
        var shows = 0
        override fun show(callback: FullScreenContentCallback) {
            shows++
            this.callback = callback
        }
    }

    private class FakeSdk : AdvertisingSdk {
        override var unitId = "configured"
        override var testConsent = false
        override var online = true
        override var canRequestAds = true
        override var consentStatus = ConsentInformation.ConsentStatus.OBTAINED
        override var privacyOptionsRequired = true
        override var purposes = "1"
        override var vendors = "0".repeat(754) + "1"
        override var hasWindowFocus = true
        override var elapsedRealtime = 1L
        val updates = mutableListOf<(Boolean) -> Unit>()
        val forms = mutableListOf<(Boolean) -> Unit>()
        val privacyForms = mutableListOf<(Boolean) -> Unit>()
        val initializations = mutableListOf<() -> Unit>()
        val loads = mutableListOf<(LoadedInterstitial?) -> Unit>()
        override fun requestConsentUpdate(done: (Boolean) -> Unit) { updates.add(done) }
        override fun showConsentForm(done: (Boolean) -> Unit) { forms.add(done) }
        override fun showPrivacyOptions(done: (Boolean) -> Unit) { privacyForms.add(done) }
        override fun initialize(done: () -> Unit) { initializations.add(done) }
        override fun load(done: (LoadedInterstitial?) -> Unit) { loads.add(done) }
    }

    private val sdk = FakeSdk()
    private val advertising = MobileAdvertising(sdk)

    private fun call(method: String): Reply = Reply().also {
        advertising.handle(MethodCall(method, null), it)
    }

    private fun refresh(): Reply {
        val result = call("refresh")
        sdk.updates.last()(true)
        sdk.forms.last()(true)
        return result
    }

    private fun prepare() {
        assertEquals(listOf(mapOf("canRequestAds" to true, "affirmative" to true)), refresh().responses)
        val initialization = call("initialize")
        assertTrue(initialization.responses.isEmpty())
        sdk.initializations.single()()
        assertEquals(listOf(null), initialization.responses)
    }

    private fun loadAd(): FakeAd {
        assertEquals(listOf(null), call("load").responses)
        return FakeAd().also { sdk.loads.last()(it) }
    }

    @Test fun `show waits for SDK success and replies once`() {
        prepare()
        val ad = loadAd()
        val result = call("show")
        assertEquals(1, ad.shows)
        assertTrue(result.responses.isEmpty())
        ad.callback!!.onAdShowedFullScreenContent()
        ad.callback!!.onAdDismissedFullScreenContent()
        assertEquals(listOf(true), result.responses)
        assertEquals(listOf(false), call("show").responses)
    }

    @Test fun `show waits for SDK failure and replies once`() {
        prepare()
        val ad = loadAd()
        val result = call("show")
        assertTrue(result.responses.isEmpty())
        ad.callback!!.onAdFailedToShowFullScreenContent(AdError(0, "failed", "test"))
        assertEquals(listOf(false), result.responses)
        assertEquals(listOf(false), call("show").responses)
    }

    @Test fun `technical permission alone after full rejection cannot initialize or load`() {
        sdk.purposes = "0"
        sdk.vendors = "0".repeat(755)
        assertEquals(listOf(mapOf("canRequestAds" to true, "affirmative" to false)), refresh().responses)
        assertBlocked()
    }

    @Test fun `affirmative consent requires technical permission and both TCF signals`() {
        sdk.canRequestAds = false
        assertEquals(listOf(mapOf("canRequestAds" to false, "affirmative" to false)), refresh().responses)
        assertBlocked()
        sdk.canRequestAds = true
        sdk.vendors = "0".repeat(755)
        assertEquals(listOf(mapOf("canRequestAds" to true, "affirmative" to false)), refresh().responses)
        assertBlocked()
        sdk.vendors = "0".repeat(754) + "1"
        sdk.purposes = ""
        assertEquals(listOf(mapOf("canRequestAds" to true, "affirmative" to false)), refresh().responses)
        assertBlocked()
    }

    @Test fun `not required consent permits advertising only without required privacy options`() {
        sdk.consentStatus = ConsentInformation.ConsentStatus.NOT_REQUIRED
        assertEquals(listOf(mapOf("canRequestAds" to true, "affirmative" to false)), refresh().responses)
        assertBlocked()
        sdk.privacyOptionsRequired = false
        sdk.purposes = ""
        sdk.vendors = ""
        prepare()
    }

    @Test fun `unknown or required consent stays blocked`() {
        for (status in listOf(ConsentInformation.ConsentStatus.UNKNOWN, ConsentInformation.ConsentStatus.REQUIRED)) {
            sdk.consentStatus = status
            assertEquals(listOf(mapOf("canRequestAds" to true, "affirmative" to false)), refresh().responses)
            assertBlocked()
        }
    }

    @Test fun `consent update and form errors invalidate previous permission`() {
        prepare()
        val ad = loadAd()
        val update = call("refresh")
        sdk.updates.last()(false)
        assertEquals(listOf(ChannelError("unavailable")), update.responses)
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, ad.shows)
        val form = call("refresh")
        sdk.updates.last()(true)
        sdk.forms.last()(false)
        assertEquals(listOf(ChannelError("unavailable")), form.responses)
        assertEquals(listOf(ChannelError("unavailable")), call("initialize").responses)
    }

    @Test fun `privacy options discard stored ad immediately and reject late load after withdrawal`() {
        prepare()
        val oldAd = loadAd()
        val privacy = call("privacyOptions")
        assertTrue(privacy.responses.isEmpty())
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, oldAd.shows)
        sdk.privacyForms.last()(true)
        call("load")
        val delayed = sdk.loads.last()
        val revoke = call("privacyOptions")
        sdk.purposes = "0"
        sdk.privacyForms.last()(true)
        assertEquals(listOf(mapOf("canRequestAds" to true, "affirmative" to false)), revoke.responses)
        val lateAd = FakeAd()
        delayed(lateAd)
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, lateAd.shows)
        call("load")
        assertEquals(2, sdk.loads.size)
    }

    @Test fun `stale consent form cannot authorize after clear`() {
        val result = call("refresh")
        sdk.updates.last()(true)
        call("clear")
        sdk.forms.last()(true)
        assertEquals(listOf(mapOf("canRequestAds" to false, "affirmative" to false)), result.responses)
        assertBlocked()
    }

    @Test fun `clear rejects old load even after renewed consent and allows new load`() {
        prepare()
        call("load")
        val delayed = sdk.loads.last()
        call("clear")
        refresh()
        call("load")
        val fresh = sdk.loads.last()
        val staleAd = FakeAd()
        delayed(staleAd)
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, staleAd.shows)
        val freshAd = FakeAd()
        fresh(freshAd)
        val shown = call("show")
        freshAd.callback!!.onAdShowedFullScreenContent()
        assertEquals(listOf(true), shown.responses)
    }

    @Test fun `late load while consent is denied is discarded even if permission returns`() {
        prepare()
        call("load")
        sdk.purposes = "0"
        val deniedAd = FakeAd()
        sdk.loads.last()(deniedAd)
        sdk.purposes = "1"
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, deniedAd.shows)
    }

    @Test fun `load failure permits retry without showing anything`() {
        prepare()
        call("load")
        call("load")
        assertEquals(1, sdk.loads.size)
        sdk.loads.single()(null)
        assertEquals(listOf(false), call("show").responses)
        val ad = loadAd()
        assertEquals(2, sdk.loads.size)
        val shown = call("show")
        ad.callback!!.onAdShowedFullScreenContent()
        assertEquals(listOf(true), shown.responses)
    }

    @Test fun `missing connection or unit ID prevents consent and advertising`() {
        sdk.online = false
        assertEquals(listOf(ChannelError("unavailable")), call("refresh").responses)
        assertBlocked()
        sdk.online = true
        sdk.unitId = ""
        assertEquals(listOf(ChannelError("unavailable")), call("refresh").responses)
        assertBlocked()
        assertTrue(sdk.updates.isEmpty())
    }

    @Test fun `already loaded ad is discarded on loss of connection or unchecked consent`() {
        prepare()
        val offlineAd = loadAd()
        sdk.online = false
        assertEquals(listOf(false), call("show").responses)
        sdk.online = true
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, offlineAd.shows)
        val revokedAd = loadAd()
        sdk.purposes = "0"
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, revokedAd.shows)
        sdk.purposes = "1"
        assertEquals(listOf(false), call("show").responses)
    }

    @Test fun `clear and close discard stored ads`() {
        prepare()
        val cleared = loadAd()
        call("clear")
        refresh()
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, cleared.shows)
        val closed = loadAd()
        advertising.close()
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, closed.shows)
    }

    @Test fun `unfocused window and expired ad are discarded`() {
        prepare()
        val unfocused = loadAd()
        sdk.hasWindowFocus = false
        assertEquals(listOf(false), call("show").responses)
        sdk.hasWindowFocus = true
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, unfocused.shows)
        val expired = loadAd()
        sdk.elapsedRealtime += 50 * 60 * 1000L
        assertEquals(listOf(false), call("show").responses)
        assertEquals(0, expired.shows)
    }

    private fun assertBlocked() {
        assertEquals(listOf(ChannelError("unavailable")), call("initialize").responses)
        call("load")
        assertEquals(listOf(false), call("show").responses)
        assertTrue(sdk.initializations.isEmpty())
        assertTrue(sdk.loads.isEmpty())
    }
}
