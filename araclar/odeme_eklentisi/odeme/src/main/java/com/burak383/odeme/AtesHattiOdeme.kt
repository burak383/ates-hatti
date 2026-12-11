package com.burak383.odeme

import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClient.BillingResponseCode
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

/**
 * Ateş Hattı: the single one-time purchase that unlocks the full game.
 *
 * GDScript side (game/satin_alma.gd):
 *   baslat(urun_id)  -> connects, reads the price and the purchases the user already owns
 *   satin_al()       -> opens Google Play's purchase sheet
 *   yenile()         -> asks Google Play again which purchases the user owns
 *
 * Signals:
 *   fiyat(String)              the product's localized price, e.g. "₺99,99"
 *   sahip(Boolean)             true when the user owns the product (purchased, acknowledged here)
 *   bekliyor()                 the purchase is pending (e.g. paid in cash at a store)
 *   hata(Int, String)          billing response code + debug message
 *   iptal()                    the user closed the purchase sheet
 */
class AtesHattiOdeme(godot: Godot) : GodotPlugin(godot), PurchasesUpdatedListener {

    private var client: BillingClient? = null
    private var urunId: String = ""
    private var urun: ProductDetails? = null

    override fun getPluginName() = "AtesHattiOdeme"

    override fun getPluginSignals(): MutableSet<SignalInfo> = mutableSetOf(
        SignalInfo("fiyat", String::class.java),
        SignalInfo("sahip", java.lang.Boolean::class.java),
        SignalInfo("bekliyor"),
        SignalInfo("hata", Integer::class.java, String::class.java),
        SignalInfo("iptal"),
    )

    @UsedByGodot
    fun baslat(id: String) {
        urunId = id
        val act = activity ?: return
        if (client == null) {
            client = BillingClient.newBuilder(act)
                .setListener(this)
                .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                .enableAutoServiceReconnection()
                .build()
        }
        val c = client ?: return
        if (c.isReady) {
            hazir()
            return
        }
        c.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(result: BillingResult) {
                if (result.responseCode == BillingResponseCode.OK) {
                    hazir()
                } else {
                    emitSignal("hata", result.responseCode, result.debugMessage)
                }
            }

            override fun onBillingServiceDisconnected() {
                // enableAutoServiceReconnection() reconnects on the next call.
            }
        })
    }

    private fun hazir() {
        urunBilgisi()
        yenile()
    }

    private fun urunBilgisi() {
        val c = client ?: return
        val params = QueryProductDetailsParams.newBuilder()
            .setProductList(
                listOf(
                    QueryProductDetailsParams.Product.newBuilder()
                        .setProductId(urunId)
                        .setProductType(BillingClient.ProductType.INAPP)
                        .build()
                )
            )
            .build()
        c.queryProductDetailsAsync(params) { result, sonuc ->
            if (result.responseCode == BillingResponseCode.OK) {
                val pd = sonuc.productDetailsList.firstOrNull { it.productId == urunId }
                urun = pd
                val fiyat = pd?.oneTimePurchaseOfferDetailsList?.firstOrNull()?.formattedPrice
                    ?: pd?.oneTimePurchaseOfferDetails?.formattedPrice
                if (fiyat != null) {
                    emitSignal("fiyat", fiyat)
                } else {
                    emitSignal("hata", BillingResponseCode.ITEM_UNAVAILABLE, "urun bulunamadi: $urunId")
                }
            } else {
                emitSignal("hata", result.responseCode, result.debugMessage)
            }
        }
    }

    @UsedByGodot
    fun yenile() {
        val c = client ?: return
        val params = QueryPurchasesParams.newBuilder()
            .setProductType(BillingClient.ProductType.INAPP)
            .build()
        c.queryPurchasesAsync(params) { result, liste ->
            if (result.responseCode == BillingResponseCode.OK) {
                isle(liste, false)
            } else {
                emitSignal("hata", result.responseCode, result.debugMessage)
            }
        }
    }

    @UsedByGodot
    fun satin_al() {
        val c = client
        val act = activity
        val pd = urun
        if (c == null || act == null || !c.isReady) {
            emitSignal("hata", BillingResponseCode.SERVICE_DISCONNECTED, "baglanti yok")
            if (urunId.isNotEmpty()) baslat(urunId)
            return
        }
        if (pd == null) {
            emitSignal("hata", BillingResponseCode.ITEM_UNAVAILABLE, "urun bilgisi yok")
            urunBilgisi()
            return
        }
        val flow = BillingFlowParams.newBuilder()
            .setProductDetailsParamsList(
                listOf(BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(pd).build())
            )
            .build()
        val r = c.launchBillingFlow(act, flow)
        if (r.responseCode != BillingResponseCode.OK) {
            emitSignal("hata", r.responseCode, r.debugMessage)
        }
    }

    override fun onPurchasesUpdated(result: BillingResult, purchases: MutableList<Purchase>?) {
        when (result.responseCode) {
            BillingResponseCode.OK -> isle(purchases ?: emptyList(), true)
            BillingResponseCode.USER_CANCELED -> emitSignal("iptal")
            BillingResponseCode.ITEM_ALREADY_OWNED -> {
                emitSignal("sahip", true)
                yenile()
            }
            else -> emitSignal("hata", result.responseCode, result.debugMessage)
        }
    }

    /** Looks at the purchases for our product: owned / pending / none. */
    private fun isle(liste: List<Purchase>, satinAlmadan: Boolean) {
        var sahipMi = false
        var bekliyorMu = false
        for (p in liste) {
            if (!p.products.contains(urunId)) continue
            when (p.purchaseState) {
                Purchase.PurchaseState.PURCHASED -> {
                    sahipMi = true
                    if (!p.isAcknowledged) onayla(p.purchaseToken)
                }
                Purchase.PurchaseState.PENDING -> bekliyorMu = true
            }
        }
        when {
            sahipMi -> emitSignal("sahip", true)
            bekliyorMu -> emitSignal("bekliyor")
            !satinAlmadan -> emitSignal("sahip", false)
        }
    }

    /** Google refunds a purchase that is not acknowledged within 3 days. */
    private fun onayla(token: String) {
        val c = client ?: return
        val params = AcknowledgePurchaseParams.newBuilder().setPurchaseToken(token).build()
        c.acknowledgePurchase(params) { result ->
            if (result.responseCode != BillingResponseCode.OK) {
                emitSignal("hata", result.responseCode, result.debugMessage)
            }
        }
    }
}
