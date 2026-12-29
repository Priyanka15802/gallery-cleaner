package app.shuddhify.engine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.net.Uri
import android.os.Handler
import android.os.Looper
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.util.concurrent.Executors
import java.util.concurrent.TimeoutException
import kotlin.coroutines.suspendCoroutine
import kotlin.math.sqrt
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * C43: reads the words on an image a second time, in another way, for the few images that the
 * first reading could not decide. Dart decides which images and what the words then count for
 * (`lib/src/scan/second_reading.dart`). On the 1,500 drawn images of C37 these two ways together
 * found the most (`docs/input/cards_trial.md`): ML Kit's reader for Latin letters, because the one
 * for Devanagari reads English less well, and the image with light and dark turned round, read
 * by the engine's own reader, because many cards have light letters on a dark ground.
 */
internal class SecondReading(
    private val context: Context,
    private val text: TextReader,
) : SecondReadingApi {
    private val main = Handler(Looper.getMainLooper())
    private val idle = WhenIdle(main, ::letGo)
    private var latin: Latin? = null

    @Volatile private var isClosed = false

    private class Latin {
        // Its own thread, so that it never waits for the other reader.
        private val thread = Executors.newSingleThreadExecutor()
        val client: TextRecognizer =
            TextRecognition.getClient(TextRecognizerOptions.Builder().setExecutor(thread).build())

        fun close() {
            client.close()
            thread.shutdown()
        }
    }

    override suspend fun readAgain(
        id: String,
        way: ReadingWay,
    ): AgainReading? =
        when (way) {
            ReadingWay.INVERTED ->
                suspendCoroutine { done ->
                    text.readPrepared(id, MAX_PIXELS, { inverted(it) }) { result ->
                        done.resumeWith(result.map { lines -> lines?.let { reading(it) } })
                    }
                }
            ReadingWay.LATIN -> readLatin(id)
            else -> null
        }

    fun close() {
        isClosed = true
        letGo()
    }

    private suspend fun readLatin(id: String): AgainReading? {
        idle.begins()
        try {
            return withContext(Dispatchers.IO) {
                openImage(context, Uri.parse(id)) { width, height ->
                    sqrt(MAX_PIXELS.toDouble() / width / height)
                }?.let { readLatin(it) }
            }
        } finally {
            idle.ends()
        }
    }

    private fun readLatin(bitmap: Bitmap): AgainReading {
        var isRead = true
        try {
            // ML Kit refuses anything smaller, and no words fit in it.
            if (bitmap.width < SMALLEST_SIDE || bitmap.height < SMALLEST_SIDE) return reading(emptyList())
            val reader = latin()
            val task = reader.client.process(InputImage.fromBitmap(bitmap, 0))
            val found =
                try {
                    task.answer()
                } catch (error: TimeoutException) {
                    giveUp(reader)
                    isRead = false
                    throw error
                }
            return reading(
                found.textBlocks.flatMap { it.lines }.mapNotNull { line ->
                    val box = line.boundingBox ?: return@mapNotNull null
                    TextLine(
                        text = line.text,
                        left = box.left.toDouble() / bitmap.width,
                        top = box.top.toDouble() / bitmap.height,
                        right = box.right.toDouble() / bitmap.width,
                        bottom = box.bottom.toDouble() / bitmap.height,
                        confidence = line.confidence.toDouble(),
                    )
                },
            )
        } finally {
            // Otherwise the model still reads it.
            if (isRead) bitmap.recycle()
        }
    }

    private fun latin(): Latin =
        synchronized(this) {
            check(!isClosed) { "The app is closed." }
            latin ?: Latin().also { latin = it }
        }

    private fun giveUp(stuck: Latin) =
        synchronized(this) {
            if (latin === stuck) {
                latin = null
                stuck.close()
            }
        }

    private fun letGo() =
        synchronized(this) {
            latin?.close()
            latin = null
        }

    private companion object {
        /** As the first reading (`text_reader.dart`). */
        const val MAX_PIXELS = 800000L

        fun reading(lines: List<TextLine>) =
            AgainReading(
                lines =
                    lines.map {
                        AgainLine(
                            text = it.text,
                            confidence = it.confidence,
                            left = it.left,
                            top = it.top,
                            right = it.right,
                            bottom = it.bottom,
                        )
                    },
                hindiLines = emptyList(),
                areas = emptyList(),
            )

        /** Light into dark and dark into light. Lets go of [picture]. */
        fun inverted(picture: Bitmap): Bitmap {
            val turned = Bitmap.createBitmap(picture.width, picture.height, Bitmap.Config.ARGB_8888)
            val paint =
                Paint().apply {
                    colorFilter =
                        ColorMatrixColorFilter(
                            ColorMatrix(
                                floatArrayOf(
                                    -1f, 0f, 0f, 0f, 255f,
                                    0f, -1f, 0f, 0f, 255f,
                                    0f, 0f, -1f, 0f, 255f,
                                    0f, 0f, 0f, 1f, 0f,
                                ),
                            ),
                        )
                }
            Canvas(turned).drawBitmap(picture, 0f, 0f, paint)
            picture.recycle()
            return turned
        }
    }
}
