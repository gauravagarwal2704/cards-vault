package com.cardswallet.cards_vault

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.QueryProductDetailsParams

/** Bounded, read-only catalog probe; never launches, acknowledges, or consumes purchases. */
internal class BillingDiagnostics(context: Context) {
    private val app = context.applicationContext
    private val handler = Handler(Looper.getMainLooper())
    private val productIds = (1..7).map { "support_tip_$it" }

    @Suppress("DEPRECATION")
    fun collect(reply: (Map<String, Any>) -> Unit) {
        val started = SystemClock.elapsedRealtime()
        val report = linkedMapOf<String, Any>(
            "packageName" to app.packageName,
            "billingLibraryVersion" to "9.1.0"
        )
        var finished = false
        var client: BillingClient? = null
        lateinit var timeout: Runnable
        fun finish(status: String) {
            if (finished) return
            finished = true
            handler.removeCallbacks(timeout)
            report["probeStatus"] = status
            report["elapsedMs"] = SystemClock.elapsedRealtime() - started
            try { client?.endConnection() } catch (_: Exception) { /* Best effort cleanup. */ }
            reply(report.toMap())
        }
        fun result(prefix: String, value: BillingResult) {
            report["${prefix}ResponseCode"] = value.responseCode
            report["${prefix}DebugMessage"] = value.debugMessage.take(400)
        }
        fun packageVersion(name: String, prefix: String) {
            try {
                val info = app.packageManager.getPackageInfo(name, 0)
                report["${prefix}Version"] = info.versionName ?: "unknown"
                report["${prefix}Build"] = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
                report["${prefix}Enabled"] = info.applicationInfo?.enabled ?: false
            } catch (_: PackageManager.NameNotFoundException) {
                report["${prefix}Version"] = "not_installed_or_not_visible"
            }
        }
        timeout = Runnable { finish("timeout") }
        handler.postDelayed(timeout, 12_000)
        try {
            packageVersion(app.packageName, "app")
            // appEnabled is deliberately not exported: only store/service status is needed.
            report.remove("appEnabled")
            packageVersion("com.android.vending", "playStore")
            packageVersion("com.google.android.gms", "playServices")
            report["installerPackage"] = try {
                if (Build.VERSION.SDK_INT >= 30) {
                    app.packageManager.getInstallSourceInfo(app.packageName).installingPackageName ?: "none"
                } else {
                    app.packageManager.getInstallerPackageName(app.packageName) ?: "none"
                }
            } catch (_: Exception) { "unavailable" }
            val billing = BillingClient.newBuilder(app)
                // This probe does not process transactions. The app's existing
                // billing plugin remains the sole purchase-processing owner.
                .setListener { _, _ -> }
                .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                .build()
            client = billing
            billing.startConnection(object : BillingClientStateListener {
                override fun onBillingServiceDisconnected() {
                    handler.post { finish("disconnected") }
                }
                override fun onBillingSetupFinished(setup: BillingResult) {
                    handler.post {
                        if (finished) return@post
                        result("setup", setup)
                        if (setup.responseCode != BillingClient.BillingResponseCode.OK) {
                            finish("setup_failed")
                            return@post
                        }
                        try {
                            result("productDetails", billing.isFeatureSupported(BillingClient.FeatureType.PRODUCT_DETAILS))
                            val query = QueryProductDetailsParams.newBuilder().setProductList(productIds.map { id ->
                                QueryProductDetailsParams.Product.newBuilder()
                                    .setProductId(id).setProductType(BillingClient.ProductType.INAPP).build()
                            }).build()
                            val queryStarted = SystemClock.elapsedRealtime()
                            billing.queryProductDetailsAsync(query) { response, products ->
                                handler.post queryResult@{
                                    if (finished) return@queryResult
                                    result("query", response)
                                    report["queryElapsedMs"] = SystemClock.elapsedRealtime() - queryStarted
                                    val returned = products.productDetailsList.map { it.productId }.filter { it in productIds }
                                    report["returnedProductIds"] = returned.joinToString(",")
                                    report["missingProductIds"] = (productIds - returned.toSet()).joinToString(",")
                                    products.unfetchedProductList.filter { it.productId in productIds }.forEach {
                                        report["${it.productId}.statusCode"] = it.statusCode
                                    }
                                    finish("completed")
                                }
                            }
                        } catch (_: Exception) { finish("query_exception") }
                    }
                }
            })
        } catch (_: Exception) { finish("probe_exception") }
    }
}
