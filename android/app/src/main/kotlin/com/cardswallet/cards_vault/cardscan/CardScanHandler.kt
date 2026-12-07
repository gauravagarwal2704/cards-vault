package com.cardswallet.cards_vault.cardscan

import android.app.Activity
import android.content.Intent
import android.view.WindowManager
import com.stripe.android.stripecardscan.cardscan.CARD_SCAN_ALLOW_SCREENSHOTS
import com.stripe.android.stripecardscan.cardscan.CARD_SCAN_RESULT_IMAGE_PATH
import com.stripe.android.stripecardscan.cardscan.CARD_SCAN_RESULT_PAN
import com.stripe.android.stripecardscan.cardscan.CARD_SCAN_RESULT_REASON
import com.stripe.android.stripecardscan.cardscan.CARD_SCAN_RESULT_SOURCE
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Launches the telemetry-free local CardScan activity for Flutter. */
class CardScanHandler(
    private val activity: Activity,
    private val diagnostic: (String, String?, String?) -> Unit = { _, _, _ -> },
) :
    MethodChannel.MethodCallHandler,
    AutoCloseable {
    private var channel: MethodChannel? = null
    private var pendingResult: MethodChannel.Result? = null

    fun register(flutterEngine: FlutterEngine) {
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).also { it.setMethodCallHandler(this) }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "scanCard") {
            result.notImplemented()
            return
        }
        if (pendingResult != null) {
            diagnostic("Native card scan rejected", null, "scan_in_progress")
            result.error("scan_in_progress", "A card scan is already running.", null)
            return
        }

        pendingResult = result
        diagnostic("Native card scan requested", "started", null)
        try {
            activity.startActivityForResult(
                Intent().setClassName(activity, CARD_SCAN_ACTIVITY).putExtra(
                    CARD_SCAN_ALLOW_SCREENSHOTS,
                    (activity.window.attributes.flags and WindowManager.LayoutParams.FLAG_SECURE) == 0,
                ),
                REQUEST_CODE,
            )
        } catch (error: Exception) {
            diagnostic("Native card scan failed", null, error.javaClass.simpleName)
            pendingResult = null
            result.error("scan_unavailable", "The local card scanner could not start.", null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val result = pendingResult ?: return true
        pendingResult = null

        val pan = data?.getStringExtra(CARD_SCAN_RESULT_PAN)
        val imagePath = data?.getStringExtra(CARD_SCAN_RESULT_IMAGE_PATH)
        if (resultCode == Activity.RESULT_OK &&
            (!pan.isNullOrBlank() || !imagePath.isNullOrBlank())
        ) {
            diagnostic("Native card scan completed", "success", null)
            result.success(
                mapOf(
                    "status" to "completed",
                    "pan" to pan,
                    "imagePath" to imagePath,
                    "source" to data?.getStringExtra(CARD_SCAN_RESULT_SOURCE),
                ),
            )
        } else {
            diagnostic(
                "Native card scan completed",
                "cancelled",
                data?.getStringExtra(CARD_SCAN_RESULT_REASON) ?: "closed",
            )
            result.success(
                mapOf(
                    "status" to "canceled",
                    "reason" to (data?.getStringExtra(CARD_SCAN_RESULT_REASON) ?: "closed"),
                ),
            )
        }
        return true
    }

    override fun close() {
        channel?.setMethodCallHandler(null)
        channel = null
        pendingResult?.error("scan_closed", "The card scanner was closed.", null)
        if (pendingResult != null) {
            diagnostic("Native card scan failed", null, "scan_closed")
        }
        pendingResult = null
    }

    private companion object {
        const val CHANNEL = "cards_wallet/card_scan"
        const val REQUEST_CODE = 7301
        const val CARD_SCAN_ACTIVITY =
            "com.stripe.android.stripecardscan.cardscan.CardScanActivity"
    }
}
