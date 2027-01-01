package com.burak383.odeme

import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClient.BillingResponseCode
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.ConsumeParams
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import com.google.android.play.core.review.ReviewManagerFactory
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

/**
 * Ateş Hattı: Google Play satın almaları (v5.59).
 *
 * Kalıcı ürünler (tam sürüm, karakterler) onaylanır (acknowledge) ve "sahip" ile bildirilir.
 * Tüketilen ürünler (kredi paketleri) "tuketim(id, token)" ile bildirilir; oyun krediyi verip
 * kaydettikten SONRA tuket(token) çağırır. Böylece uygulama arada kapanırsa kredi kaybolmaz,
 * token oyunda kayıtlı olduğu için de iki kez verilmez.
 *
 * GDScript (game/satin_alma.gd):
 *   baslat(kalicilar_csv, tuketilenler_csv)
 *   satin_al(urun_id)
 *   yenile()
 *   tuket(token)
 *   puan_iste()   13.2: Google'ın kendi puanlama penceresi; göstermeye Google karar verir, sonuç bildirilmez
 *
 * Sinyaller:
 *   fiyat(id: String, fiyat: String)
 *   sahip(id: String, var_mi: Boolean)   kalıcı ürün için; yenile() her kalıcı ürün için bir kez yollar
 *   tuketim(id: String, token: String)   ödenmiş, henüz tüketilmemiş kredi paketi
 *   tuketildi(token: String)
 *   bekliyor(id: String)
 *   hata(kod: Int, mesaj: String)
 *   iptal()
 */
class AtesHattiOdeme(godot: Godot) : GodotPlugin(godot), PurchasesUpdatedListener {

    private var client: BillingClient? = null
    private var kalicilar: List<String> = emptyList()
    private var tuketilenler: List<String> = emptyList()
    private val urunler = HashMap<String, ProductDetails>()

    override fun getPluginName() = "AtesHattiOdeme"

    override fun getPluginSignals(): MutableSet<SignalInfo> = mutableSetOf(
        SignalInfo("fiyat", String::class.java, String::class.java),
        SignalInfo("sahip", String::class.java, java.lang.Boolean::class.java),
        SignalInfo("tuketim", String::class.java, String::class.java),
        SignalInfo("tuketildi", String::class.java),
        SignalInfo("bekliyor", String::class.java),
        SignalInfo("hata", Integer::class.java, String::class.java),
        SignalInfo("iptal"),
    )

    @UsedByGodot
    fun puan_iste() {
        val act = activity ?: return
        val m = ReviewManagerFactory.create(act)
        m.requestReviewFlow().addOnCompleteListener { t ->
            if (t.isSuccessful) act.runOnUiThread { m.launchReviewFlow(act, t.result) }
        }
    }

    private fun liste(csv: String) = csv.split(',').map { it.trim() }.filter { it.isNotEmpty() }

    @UsedByGodot
    fun baslat(kalici: String, tuketilen: String) {
        kalicilar = liste(kalici)
        tuketilenler = liste(tuketilen)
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
                // enableAutoServiceReconnection() bir sonraki çağrıda yeniden bağlanır.
            }
        })
    }

    private fun hazir() {
        urunBilgisi()
        yenile()
    }

    private fun urunBilgisi() {
        val c = client ?: return
        val hepsi = kalicilar + tuketilenler
        if (hepsi.isEmpty()) return
        val params = QueryProductDetailsParams.newBuilder()
            .setProductList(hepsi.map {
                QueryProductDetailsParams.Product.newBuilder()
                    .setProductId(it)
                    .setProductType(BillingClient.ProductType.INAPP)
                    .build()
            })
            .build()
        c.queryProductDetailsAsync(params) { result, sonuc ->
            if (result.responseCode == BillingResponseCode.OK) {
                for (pd in sonuc.productDetailsList) {
                    urunler[pd.productId] = pd
                    val f = pd.oneTimePurchaseOfferDetailsList?.firstOrNull()?.formattedPrice
                        ?: pd.oneTimePurchaseOfferDetails?.formattedPrice
                    if (f != null) emitSignal("fiyat", pd.productId, f)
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
                isle(liste, true)
            } else {
                emitSignal("hata", result.responseCode, result.debugMessage)
            }
        }
    }

    @UsedByGodot
    fun satin_al(id: String) {
        val c = client
        val act = activity
        if (c == null || act == null || !c.isReady) {
            emitSignal("hata", BillingResponseCode.SERVICE_DISCONNECTED, "baglanti yok")
            baslat(kalicilar.joinToString(","), tuketilenler.joinToString(","))
            return
        }
        val pd = urunler[id]
        if (pd == null) {
            emitSignal("hata", BillingResponseCode.ITEM_UNAVAILABLE, "urun bilgisi yok: $id")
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

    @UsedByGodot
    fun tuket(token: String) {
        val c = client ?: return
        c.consumeAsync(ConsumeParams.newBuilder().setPurchaseToken(token).build()) { result, t ->
            if (result.responseCode == BillingResponseCode.OK) {
                emitSignal("tuketildi", t)
            } else {
                emitSignal("hata", result.responseCode, result.debugMessage)
            }
        }
    }

    override fun onPurchasesUpdated(result: BillingResult, purchases: MutableList<Purchase>?) {
        when (result.responseCode) {
            BillingResponseCode.OK -> isle(purchases ?: emptyList(), false)
            BillingResponseCode.USER_CANCELED -> emitSignal("iptal")
            BillingResponseCode.ITEM_ALREADY_OWNED -> yenile()
            else -> emitSignal("hata", result.responseCode, result.debugMessage)
        }
    }

    /** tumu = true: Google'ın bütün listesi (sahip olunmayan kalıcılar için de "sahip false" yollanır). */
    private fun isle(liste: List<Purchase>, tumu: Boolean) {
        val sahipOlunan = HashSet<String>()
        for (p in liste) {
            for (id in p.products) {
                when (p.purchaseState) {
                    Purchase.PurchaseState.PURCHASED -> {
                        if (id in tuketilenler) {
                            emitSignal("tuketim", id, p.purchaseToken)
                        } else {
                            sahipOlunan.add(id)
                            if (!p.isAcknowledged) onayla(p.purchaseToken)
                        }
                    }
                    Purchase.PurchaseState.PENDING -> emitSignal("bekliyor", id)
                }
            }
        }
        for (id in kalicilar) {
            if (id in sahipOlunan) emitSignal("sahip", id, true)
            else if (tumu) emitSignal("sahip", id, false)
        }
    }

    /** Google, 3 gün içinde onaylanmayan satın almayı iade eder. */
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
