package com.stripe.android.stripecardscan.payment.ml

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Rect
import android.util.Size
import androidx.annotation.VisibleForTesting
import com.stripe.android.camera.framework.image.cropCameraPreviewToViewFinder
import com.stripe.android.camera.framework.image.scale
import com.stripe.android.mlcore.base.InterpreterOptionsWrapper
import com.stripe.android.mlcore.base.InterpreterWrapper
import com.stripe.android.stripecardscan.framework.FetchedData
import com.stripe.android.stripecardscan.framework.image.MLImage
import com.stripe.android.stripecardscan.framework.image.toMLImage
import com.stripe.android.stripecardscan.framework.ml.TFLAnalyzerFactory
import com.stripe.android.stripecardscan.framework.ml.TensorFlowLiteAnalyzer
import com.stripe.android.stripecardscan.framework.ml.ssd.adjustLocations
import com.stripe.android.stripecardscan.framework.ml.ssd.softMax
import com.stripe.android.stripecardscan.framework.ml.ssd.toRectForm
import com.stripe.android.stripecardscan.framework.util.reshape
import com.stripe.android.stripecardscan.payment.card.isValidPan
import com.stripe.android.stripecardscan.payment.ml.ssd.OcrFeatureMapSizes
import com.stripe.android.stripecardscan.payment.ml.ssd.combinePriors
import com.stripe.android.stripecardscan.payment.ml.ssd.determineLayoutAndFilter
import com.stripe.android.stripecardscan.payment.ml.ssd.extractPredictions
import com.stripe.android.stripecardscan.payment.ml.ssd.rearrangeOCRArray
import java.nio.ByteBuffer

/** Training images are normalized with mean 127.5 and std 128.5. */
private const val IMAGE_MEAN = 127.5f
private const val IMAGE_STD = 128.5f

/**
 * We use the output from last two layers with feature maps 19x19 and 10x10
 * and for each feature map activation we have 6 priors, so total priors are
 * 19x19x6 + 10x10x6 = 2766
 */
private const val NUM_OF_PRIORS = 3420

/**
 * For each activation in our feature map, we have predictions for 6 bounding boxes
 * of different aspect ratios
 */
private const val NUM_OF_PRIORS_PER_ACTIVATION = 3

/**
 * We can detect a total of 10 numbers (0 - 9) plus the background class
 */
private const val NUM_OF_CLASSES = 11

/**
 * Each prior or bounding box can be represented by 4 coordinates
 * XMin, YMin, XMax, YMax.
 */
private const val NUM_OF_COORDINATES = 4

/**
 * Represents the total number of data points for locations
 */
private const val NUM_LOC = NUM_OF_COORDINATES * NUM_OF_PRIORS

/**
 * Represents the total number of data points for classes
 */
private const val NUM_CLASS = NUM_OF_CLASSES * NUM_OF_PRIORS

private const val PROB_THRESHOLD = 0.50f
private const val IOU_THRESHOLD = 0.50f
private const val CENTER_VARIANCE = 0.1f
private const val SIZE_VARIANCE = 0.2f
private const val LIMIT = 20

@VisibleForTesting(otherwise = VisibleForTesting.PRIVATE)
internal const val VERTICAL_THRESHOLD = 2.0f

private val FEATURE_MAP_SIZES =
    OcrFeatureMapSizes(
        layerOneWidth = 38,
        layerOneHeight = 24,
        layerTwoWidth = 19,
        layerTwoHeight = 12
    )

/**
 * This value should never change, and is thread safe.
 */
private val PRIORS = combinePriors(SSDOcr.Factory.TRAINED_IMAGE_SIZE)

/**
 * This model performs SSD OCR recognition on a card.
 */
internal class SSDOcr private constructor(interpreter: InterpreterWrapper) :
    TensorFlowLiteAnalyzer<
        SSDOcr.Input,
        Array<ByteBuffer>,
        SSDOcr.Prediction,
        Map<Int, Array<FloatArray>>
        >(interpreter) {

    data class Input(
        val ssdOcrImage: MLImage,
        val acceptedFrameCandidate: Bitmap,
    ) : AutoCloseable {
        internal fun releaseMlResources() {
            ssdOcrImage.close()
        }

        override fun close() {
            releaseMlResources()
            if (!acceptedFrameCandidate.isRecycled) acceptedFrameCandidate.recycle()
        }
    }

    data class Prediction(val pan: String?) {

        /**
         * Force a generic toString method to prevent leaking information about this class'
         * parameters after R8. Without this method, this `data class` will automatically generate a
         * toString which retains the original names of the parameters even after obfuscation.
         */
        override fun toString(): String {
            return "Prediction"
        }
    }

    companion object {
        /**
         * Convert a camera preview image into a SSDOcr input
         */
        fun cameraPreviewToInput(
            cameraPreviewImage: Bitmap,
            previewBounds: Rect,
            cardFinder: Rect,
            rotation: Float,
            bandAlignment: Float? = null,
        ): Input {
            val croppedCard = cropCameraPreviewToViewFinder(
                cameraPreviewImage,
                previewBounds,
                cardFinder,
            )
            return createInput(croppedCard, rotation, bandAlignment)
        }

        /**
         * Prepare a gallery image for the same SSD PAN model used by live camera frames.
         * Gallery photos do not have preview/view-finder coordinates, so use the largest
         * centered crop matching a payment card's trained aspect ratio.
         */
        fun galleryBitmapToInput(bitmap: Bitmap): Input {
            val targetAspect = Factory.TRAINED_IMAGE_SIZE.width.toFloat() /
                Factory.TRAINED_IMAGE_SIZE.height
            val sourceAspect = bitmap.width.toFloat() / bitmap.height
            val cropWidth: Int
            val cropHeight: Int
            if (sourceAspect > targetAspect) {
                cropHeight = bitmap.height
                cropWidth = (cropHeight * targetAspect).toInt().coerceAtMost(bitmap.width)
            } else {
                cropWidth = bitmap.width
                cropHeight = (cropWidth / targetAspect).toInt().coerceAtMost(bitmap.height)
            }
            val left = ((bitmap.width - cropWidth) / 2).coerceAtLeast(0)
            val top = ((bitmap.height - cropHeight) / 2).coerceAtLeast(0)
            val cropped = Bitmap.createBitmap(bitmap, left, top, cropWidth, cropHeight).let {
                if (it === bitmap) {
                    bitmap.copy(Bitmap.Config.ARGB_8888, false)
                } else {
                    it
                }
            }
            return createInput(cropped)
        }

        /**
         * Fit the card into the model without stretching the digits. Upright
         * portrait cards also get overlapping top and bottom samples, which
         * increase the size of a horizontal PAN in the model input.
         */
        private fun fitPortraitInput(
            card: Bitmap,
            rotation: Float,
            bandAlignment: Float?,
        ): Bitmap {
            val size = Factory.TRAINED_IMAGE_SIZE
            val source = RectF(0f, 0f, card.width.toFloat(), card.height.toFloat())
            if (bandAlignment != null) {
                val bandHeight = source.height() * 0.6f
                source.top = (source.height() - bandHeight) * bandAlignment
                source.bottom = source.top + bandHeight
            }
            val rotated = RectF(source)
            val transform = Matrix().apply {
                setRotate(rotation)
                mapRect(rotated)
            }
            transform.postConcat(Matrix().apply {
                setRectToRect(
                    rotated,
                    RectF(0f, 0f, size.width.toFloat(), size.height.toFloat()),
                    Matrix.ScaleToFit.CENTER,
                )
            })
            val input = Bitmap.createBitmap(size.width, size.height, Bitmap.Config.ARGB_8888)
            Canvas(input).apply {
                drawColor(Color.rgb(128, 128, 128))
                val destination = RectF(source)
                transform.mapRect(destination)
                clipRect(destination)
                drawBitmap(card, transform, Paint(Paint.FILTER_BITMAP_FLAG))
            }
            return input
        }

        private fun createInput(
            croppedCard: Bitmap,
            rotation: Float = 0f,
            bandAlignment: Float? = null,
        ): Input {
            var scaledCard: Bitmap? = null
            return try {
                val scaled = if (croppedCard.width < croppedCard.height) {
                    fitPortraitInput(croppedCard, rotation, bandAlignment)
                } else {
                    croppedCard.scale(Factory.TRAINED_IMAGE_SIZE)
                }
                scaledCard = scaled
                Input(
                    ssdOcrImage = scaled.toMLImage(
                        mean = IMAGE_MEAN,
                        std = IMAGE_STD,
                    ),
                    // The aggregator owns this crop after successful analysis.
                    acceptedFrameCandidate = croppedCard,
                )
            } catch (t: Throwable) {
                if (!croppedCard.isRecycled) croppedCard.recycle()
                throw t
            } finally {
                scaledCard?.let { scaled ->
                    if (scaled !== croppedCard && !scaled.isRecycled) scaled.recycle()
                }
            }
        }
    }

    override suspend fun analyze(data: Input, state: Any): Prediction {
        var succeeded = false
        return try {
            super.analyze(data, state).also { succeeded = true }
        } finally {
            // The model no longer needs its direct input buffer after analyze.
            // On failure, the aggregator never receives the bitmap either.
            if (succeeded) data.releaseMlResources() else data.close()
        }
    }

    override suspend fun transformData(data: Input): Array<ByteBuffer> =
        arrayOf(data.ssdOcrImage.getData())

    override suspend fun interpretMLOutput(
        data: Input,
        mlOutput: Map<Int, Array<FloatArray>>
    ): Prediction {
        val outputClasses = mlOutput[0] ?: arrayOf(FloatArray(NUM_CLASS))
        val outputLocations = mlOutput[1] ?: arrayOf(FloatArray(NUM_LOC))

        val boxes = rearrangeOCRArray(
            locations = outputLocations,
            featureMapSizes = FEATURE_MAP_SIZES,
            numberOfPriors = NUM_OF_PRIORS_PER_ACTIVATION,
            locationsPerPrior = NUM_OF_COORDINATES
        ).reshape(NUM_OF_COORDINATES)
        boxes.adjustLocations(
            priors = PRIORS,
            centerVariance = CENTER_VARIANCE,
            sizeVariance = SIZE_VARIANCE
        )
        boxes.forEach { it.toRectForm() }

        val scores = rearrangeOCRArray(
            locations = outputClasses,
            featureMapSizes = FEATURE_MAP_SIZES,
            numberOfPriors = NUM_OF_PRIORS_PER_ACTIVATION,
            locationsPerPrior = NUM_OF_CLASSES
        ).reshape(NUM_OF_CLASSES)
        scores.forEach { it.softMax() }

        val detectedBoxes = determineLayoutAndFilter(
            extractPredictions(
                scores = scores,
                boxes = boxes,
                probabilityThreshold = PROB_THRESHOLD,
                intersectionOverUnionThreshold = IOU_THRESHOLD,
                limit = LIMIT,
                classifierToLabel = { if (it == 10) 0 else it }
            ),
            VERTICAL_THRESHOLD
        )

        val predictedNumber = detectedBoxes.map { it.label }.joinToString("")
        return if (isValidPan(predictedNumber)) {
            Prediction(predictedNumber)
        } else {
            Prediction(null)
        }
    }

    override suspend fun executeInference(
        tfInterpreter: InterpreterWrapper,
        data: Array<ByteBuffer>
    ): Map<Int, Array<FloatArray>> {
        val mlOutput = mapOf(
            0 to arrayOf(FloatArray(NUM_CLASS)),
            1 to arrayOf(FloatArray(NUM_LOC))
        )

        @Suppress("UNCHECKED_CAST")
        tfInterpreter.runForMultipleInputsOutputs(data as Array<Any>, mlOutput)
        return mlOutput
    }

    /**
     * A factory for creating instances of this analyzer.
     */
    class Factory(
        context: Context,
        fetchedModel: FetchedData,
        threads: Int = DEFAULT_THREADS
    ) : TFLAnalyzerFactory<Input, Prediction, SSDOcr>(context, fetchedModel) {
        companion object {
            private const val DEFAULT_THREADS = 4

            val TRAINED_IMAGE_SIZE = Size(600, 375)
        }

        override val tfOptions = InterpreterOptionsWrapper.Builder()
            .numThreads(threads)
            .build()

        override suspend fun newInstance(): SSDOcr? = createInterpreter()?.let { SSDOcr(it) }
    }
}
