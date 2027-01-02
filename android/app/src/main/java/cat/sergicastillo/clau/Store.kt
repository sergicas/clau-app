package cat.sergicastillo.clau

import android.app.Activity
import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams

/**
 * Les compres de Clau a Android, com a l'iPhone (`Store.swift`): els nivells 1 i 2 són gratuïts, i els nivells 3, 4 i 5
 * es desbloquegen cadascun per sempre amb una compra única de Google Play (un producte no consumible).
 *
 * Qui diu què està desbloquejat és Google Play: en obrir l'app, en tornar-hi i després de cada compra se li pregunta
 * quines compres s'han fet. Les que ja se saben es desen a l'aparell perquè, sense connexió, el nivell continuï obert.
 *
 * @param everythingOpen Només a les proves (la versió de proves, DEBUG): tots els nivells oberts.
 * @param offline Només a les proves: no es connecta a Google Play, i el preu és el d'exemple.
 */
class Store(context: Context, private val everythingOpen: Boolean = false, private val offline: Boolean = false) {
    companion object {
        /** Els identificadors dels productes: els mateixos que a l'App Store. */
        val productIds = mapOf(
            3 to "cat.sergicastillo.clau.level3",
            4 to "cat.sergicastillo.clau.level4",
            5 to "cat.sergicastillo.clau.level5",
        )
        val freeLevels = setOf(1, 2)
        private const val OWNED = "nivells-comprats"
    }

    enum class Outcome { PURCHASED, PENDING, CANCELLED, FAILED }

    private val prefs = context.getSharedPreferences("compres", Context.MODE_PRIVATE)

    /** Els nivells comprats (3, 4 o 5). */
    var owned by mutableStateOf(prefs.getStringSet(OWNED, emptySet())!!.mapNotNull { it.toIntOrNull() }.toSet())
        private set

    /** El preu de cada nivell, tal com el diu Google Play, amb la moneda del país (per exemple, «2,95 €»). */
    var prices by mutableStateOf(if (offline) productIds.keys.associateWith { "2,95 €" } else emptyMap())
        private set

    /** Si no s'han pogut carregar els productes (sense connexió, o sense Google Play). */
    var loadFailed by mutableStateOf(false)
        private set

    /** Què ha passat amb l'última compra: l'espera la pantalla de compra. */
    var lastOutcome by mutableStateOf<Outcome?>(null)
        private set

    private var details: Map<Int, ProductDetails> = emptyMap()

    private val client: BillingClient? = if (offline) null else BillingClient.newBuilder(context)
        .setListener { result, purchases -> onPurchases(result, purchases) }
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
        .build()

    fun isUnlocked(level: Int): Boolean = everythingOpen || level in freeLevels || level in owned

    fun isUnlocked(lesson: Lesson, course: Course): Boolean = isUnlocked(course.levelOf(lesson))

    /** Es connecta a Google Play, carrega els preus i mira quines compres hi ha. Es pot cridar cada cop que l'app torna. */
    fun start() {
        val client = client ?: return
        if (client.isReady) {
            refresh()
            if (details.isEmpty()) loadProducts()
            return
        }
        client.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(result: BillingResult) {
                if (result.responseCode == BillingClient.BillingResponseCode.OK) {
                    loadProducts()
                    refresh()
                } else {
                    loadFailed = true
                }
            }

            override fun onBillingServiceDisconnected() {}
        })
    }

    fun end() {
        client?.endConnection()
    }

    private fun loadProducts() {
        val client = client ?: return
        val products = productIds.values.map {
            QueryProductDetailsParams.Product.newBuilder().setProductId(it).setProductType(BillingClient.ProductType.INAPP).build()
        }
        client.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder().setProductList(products).build()) { result, found ->
            val list = found.productDetailsList
            if (result.responseCode != BillingClient.BillingResponseCode.OK || list.isEmpty()) {
                loadFailed = true
                return@queryProductDetailsAsync
            }
            val byLevel = list.mapNotNull { product -> productIds.entries.firstOrNull { it.value == product.productId }?.let { it.key to product } }.toMap()
            details = byLevel
            prices = byLevel.mapNotNull { (level, product) -> product.oneTimePurchaseOfferDetails?.formattedPrice?.let { level to it } }.toMap()
            loadFailed = false
        }
    }

    /** Pregunta a Google Play quines compres s'han fet: serveix també per restaurar-les en un aparell nou. */
    fun refresh(done: ((Boolean) -> Unit)? = null) {
        val client = client
        if (client == null || !client.isReady) {
            done?.invoke(false)
            return
        }
        client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build()) { result, purchases ->
            if (result.responseCode != BillingClient.BillingResponseCode.OK) {
                done?.invoke(false)
                return@queryPurchasesAsync
            }
            // Google Play és qui mana: si una compra s'ha retornat, ja no hi és i el nivell es torna a tancar.
            saveOwned(purchases.filter { it.purchaseState == Purchase.PurchaseState.PURCHASED }.flatMap { levelsOf(it) }.toSet())
            purchases.forEach { acknowledge(it) }
            done?.invoke(true)
        }
    }

    /** Obre la finestra de compra de Google Play per a un nivell. El resultat arriba a `lastOutcome`. */
    fun buy(activity: Activity, level: Int): Boolean {
        val client = client ?: return false
        val product = details[level] ?: return false
        lastOutcome = null
        val params = BillingFlowParams.newBuilder().setProductDetailsParamsList(
            listOf(BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(product).build()),
        ).build()
        val result = client.launchBillingFlow(activity, params)
        if (result.responseCode != BillingClient.BillingResponseCode.OK) lastOutcome = Outcome.FAILED
        return result.responseCode == BillingClient.BillingResponseCode.OK
    }

    private fun onPurchases(result: BillingResult, purchases: List<Purchase>?) {
        when (result.responseCode) {
            BillingClient.BillingResponseCode.OK -> {
                val list = purchases.orEmpty()
                val bought = list.filter { it.purchaseState == Purchase.PurchaseState.PURCHASED }
                if (bought.isNotEmpty()) saveOwned(owned + bought.flatMap { levelsOf(it) })
                list.forEach { acknowledge(it) }
                lastOutcome = when {
                    bought.isNotEmpty() -> Outcome.PURCHASED
                    list.any { it.purchaseState == Purchase.PurchaseState.PENDING } -> Outcome.PENDING
                    else -> Outcome.FAILED
                }
            }
            BillingClient.BillingResponseCode.USER_CANCELED -> lastOutcome = Outcome.CANCELLED
            // Ja era seu (per exemple, comprat en un altre aparell): es mira a Google Play i s'obre.
            BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED -> refresh { lastOutcome = if (it) Outcome.PURCHASED else Outcome.FAILED }
            else -> lastOutcome = Outcome.FAILED
        }
    }

    /** Cada compra s'ha de confirmar a Google Play: si no es confirma en tres dies, Google la retorna. */
    private fun acknowledge(purchase: Purchase) {
        val client = client ?: return
        if (purchase.purchaseState != Purchase.PurchaseState.PURCHASED || purchase.isAcknowledged) return
        client.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(purchase.purchaseToken).build()) {}
    }

    private fun levelsOf(purchase: Purchase): List<Int> =
        purchase.products.mapNotNull { id -> productIds.entries.firstOrNull { it.value == id }?.key }

    private fun saveOwned(levels: Set<Int>) {
        owned = levels
        prefs.edit().putStringSet(OWNED, levels.map { it.toString() }.toSet()).apply()
    }
}
