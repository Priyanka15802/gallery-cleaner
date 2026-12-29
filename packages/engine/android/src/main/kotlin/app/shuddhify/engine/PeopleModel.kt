package app.shuddhify.engine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Rect
import org.tensorflow.lite.Interpreter
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.abs

/**
 * Says how sure it is that somebody is on an image, also from behind or far away, where no face can
 * be seen. The model is EfficientDet-Lite0 with whole numbers (Apache 2.0), a file in this package.
 * It runs on the processor and downloads nothing.
 */
internal class PeopleModel(
    private val context: Context,
) {
    private var model: Interpreter? = null

    @Volatile private var isClosed = false

    /**
     * From 0 to 1, for one part of the image. From [limit] on it counts as somebody.
     *
     * The quick way of running the model rounds a little differently, by up to 0.08. So near the
     * limit the exact way has the last word, and what counts as somebody stays the same.
     */
    @Synchronized
    fun look(
        image: Bitmap,
        part: Rect,
        limit: Double,
    ): Double {
        // Whoever closes it waits for this part of the image, and not for the others.
        check(!isClosed) { "The app is closed." }
        val pixels = pixels(image, part)
        val quick = run(model ?: open(isQuick = true).also { model = it }, pixels)
        if (abs(quick - limit) > DOUBT) return quick
        pixels.rewind()
        // Seldom, so it is not kept: it takes 20 MB.
        return open(isQuick = false).use { run(it, pixels) }
    }

    private fun run(
        interpreter: Interpreter,
        pixels: ByteBuffer,
    ): Double {
        // Two answers, the places and the scores, in an order that the file decides.
        val outputs = (0 until interpreter.outputTensorCount).map { interpreter.getOutputTensor(it) }
        val answers =
            outputs.map { ByteBuffer.allocateDirect(it.numBytes()).order(ByteOrder.nativeOrder()) }
        interpreter.runForMultipleInputsOutputs(
            arrayOf<Any>(pixels),
            answers.withIndex().associate { (index, answer) -> index to answer as Any },
        )
        val place = outputs.indexOfFirst { it.shape().last() == KINDS }
        check(place >= 0) { "The model for people has changed." }
        answers[place].rewind()
        val scores = answers[place].asFloatBuffer()
        var best = 0f
        // People are the first of the kinds of things it knows.
        for (at in 0 until scores.limit() step KINDS) best = maxOf(best, scores.get(at))
        return best.toDouble()
    }

    /** For good. Waits while a part is being looked at, so not for the main thread. */
    fun close() {
        isClosed = true
        letGo()
    }

    /** Gives its memory back. The next look opens it again. */
    @Synchronized
    fun letGo() {
        model?.close()
        model = null
    }

    private fun open(isQuick: Boolean): Interpreter {
        val file = context.assets.open("people.tflite").use { it.readBytes() }
        val buffer = ByteBuffer.allocateDirect(file.size).order(ByteOrder.nativeOrder())
        buffer.put(file).rewind()
        return Interpreter(buffer, Interpreter.Options().setNumThreads(1).setUseXNNPACK(isQuick))
    }

    /** The part squeezed into the model's square, three bytes for each pixel. */
    private fun pixels(
        image: Bitmap,
        part: Rect,
    ): ByteBuffer {
        val isWhole = part.width() == image.width && part.height() == image.height
        val bitmap =
            if (isWhole) {
                image
            } else {
                Bitmap.createBitmap(image, part.left, part.top, part.width(), part.height())
            }
        // Halves first, so that a person far away fades instead of breaking up.
        var small = bitmap
        while (small.width >= SIDE * 2 && small.height >= SIDE * 2) {
            small = scaled(small, small.width / 2, small.height / 2, bitmap)
        }
        small = scaled(small, SIDE, SIDE, bitmap)
        val colours = IntArray(SIDE * SIDE)
        small.getPixels(colours, 0, SIDE, 0, 0, SIDE, SIDE)
        if (small !== bitmap) small.recycle()
        if (bitmap !== image) bitmap.recycle()
        val result = ByteBuffer.allocateDirect(SIDE * SIDE * 3)
        for (colour in colours) {
            result.put((colour shr 16).toByte()).put((colour shr 8).toByte()).put(colour.toByte())
        }
        result.rewind()
        return result
    }

    private companion object {
        const val SIDE = 320
        const val KINDS = 90

        /** More than the two ways differed on 1,863 pictures. */
        const val DOUBT = 0.1
    }
}
