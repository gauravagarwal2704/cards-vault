package com.stripe.android.stripecardscan.payment.ml

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class ScannerBitmapLifecycleTest {
    @Test
    fun portraitInputRotatesOnlyTheModelImageAndKeepsTheWholeCardCrop() {
        val source = Bitmap.createBitmap(400, 600, Bitmap.Config.ARGB_8888)
        Canvas(source).apply {
            drawColor(Color.BLUE)
            drawRect(0f, 0f, 400f, 300f, Paint().apply { color = Color.RED })
        }

        try {
            val preview = Rect(0, 0, 400, 600)
            val card = Rect(10, 10, 390, 590)

            SSDOcr.cameraPreviewToInput(source, preview, card, 0f).use { upright ->
                assertEquals(380, upright.acceptedFrameCandidate.width)
                assertEquals(580, upright.acceptedFrameCandidate.height)
                assertTrue(redChannelAt(upright, 300, 50) > 0.9f)
                assertTrue(redChannelAt(upright, 300, 325) < -0.9f)
                assertTrue(redChannelAt(upright, 50, 50) in -0.03f..0.03f)
            }

            SSDOcr.cameraPreviewToInput(source, preview, card, 90f).use { rotated ->
                assertEquals(Color.RED, rotated.acceptedFrameCandidate.getPixel(50, 50))
                assertTrue(redChannelAt(rotated, 500, 185) > 0.9f)
                assertTrue(redChannelAt(rotated, 100, 185) < -0.9f)
            }

            assertFalse(source.isRecycled)
        } finally {
            source.recycle()
        }
    }

    private fun redChannelAt(input: SSDOcr.Input, x: Int, y: Int): Float {
        val byteOffset = (y * input.ssdOcrImage.width + x) * 3 * Float.SIZE_BYTES
        return input.ssdOcrImage.getData().getFloat(byteOffset)
    }

    @Test
    fun repeatedGalleryInputsRecycleFramesAndReuseNativeModelBuffers() {
        val source = Bitmap.createBitmap(1600, 1000, Bitmap.Config.ARGB_8888)
        val bufferIdentities = mutableSetOf<Int>()

        try {
            repeat(25) {
                val input = SSDOcr.galleryBitmapToInput(source)
                val acceptedFrame = input.acceptedFrameCandidate
                bufferIdentities += System.identityHashCode(input.ssdOcrImage.getData())

                input.close()

                assertTrue(acceptedFrame.isRecycled)
                assertThrows(IllegalStateException::class.java) {
                    input.ssdOcrImage.getData()
                }
            }

            // Sequential scans should reuse one 600x375 direct model buffer.
            assertEquals(1, bufferIdentities.size)
            assertFalse(source.isRecycled)
        } finally {
            source.recycle()
        }
    }
}
