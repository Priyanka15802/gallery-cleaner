package app.shuddhify.engine

import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Task
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
import java.util.concurrent.Executors
import java.util.concurrent.TimeoutException
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * Reads the words on an image with the model inside the app. Nothing is downloaded. The model for
 * Devanagari reads English letters too.
 */
internal class TextReader(
    private val context: Context,
) : TextApi {
    // As many as Dart asks for at once: one image can be opened while others are being read.
    private val workers = Executors.newCachedThreadPool()
    private val main = Handler(Looper.getMainLooper())
    private val recognizers = mutableMapOf<Long, Recognizer>()
    private val idle = WhenIdle(main, ::letGo)

    @Volatile private var isClosed = false

    private class Recognizer {
        // ML Kit hands out the same recognizer again unless the options differ.
        private val thread = Executors.newSingleThreadExecutor()
        val client: TextRecognizer =
            TextRecognition.getClient(
                DevanagariTextRecognizerOptions.Builder().setExecutor(thread).build(),
            )

        fun close() {
            client.close()
            thread.shutdown()
        }
    }

    override fun readText(
        uri: String,
        maxPixels: Long,
        reader: Long,
        top: Double,
        bottom: Double,
        callback: (Result<List<TextLine>?>) -> Unit,
    ) {
        idle.begins()
        workers.execute {
            val result =
                runCatching {
                    openImage(context, Uri.parse(uri)) { width, height ->
                        sqrt(maxPixels.toDouble() / width / height)
                    }?.let { read(it, reader, top, bottom) }
                }
            main.post {
                idle.ends()
                callback(result)
            }
        }
    }

    /**
     * C43: reads [uri] once more after [prepare] has changed the picture (`SecondReading.kt`).
     * [prepare] gets the picture and gives it back changed, and lets go of the one it got.
     */
    internal fun readPrepared(
        uri: String,
        maxPixels: Long,
        prepare: (Bitmap) -> Bitmap,
        callback: (Result<List<TextLine>?>) -> Unit,
    ) {
        idle.begins()
        workers.execute {
            val result =
                runCatching {
                    openImage(context, Uri.parse(uri)) { width, height ->
                        sqrt(maxPixels.toDouble() / width / height)
                    }?.let { read(prepare(it), 0, 0.0, 1.0) }
                }
            main.post {
                idle.ends()
                callback(result)
            }
        }
    }

    fun close() {
        isClosed = true
        workers.shutdownNow()
        letGo()
    }

    private fun letGo() =
        synchronized(recognizers) {
            recognizers.values.forEach { it.close() }
            recognizers.clear()
        }

    private fun recognizer(reader: Long): Recognizer =
        synchronized(recognizers) {
            check(!isClosed) { "The app is closed." }
            recognizers.getOrPut(reader) { Recognizer() }
        }

    /** One that does not answer would hold up every image after this one. */
    private fun giveUp(
        reader: Long,
        stuck: Recognizer,
    ) = synchronized(recognizers) {
        if (recognizers.remove(reader, stuck)) stuck.close()
    }

    private fun read(
        bitmap: Bitmap,
        reader: Long,
        top: Double,
        bottom: Double,
    ): List<TextLine> {
        val from = (bitmap.height * top).roundToInt().coerceIn(0, bitmap.height - 1)
        val to = (bitmap.height * bottom).roundToInt().coerceIn(from + 1, bitmap.height)
        // The same image when it is all of it.
        val part = Bitmap.createBitmap(bitmap, 0, from, bitmap.width, to - from)
        var reading: Task<Text>? = null
        try {
            // ML Kit refuses anything smaller, and no words fit in it.
            if (part.width < SMALLEST_SIDE || part.height < SMALLEST_SIDE) return emptyList()
            val recognizer = recognizer(reader)
            val text =
                try {
                    recognizer.client
                        .process(InputImage.fromBitmap(part, 0))
                        .also { reading = it }
                        .answer()
                } catch (error: TimeoutException) {
                    giveUp(reader, recognizer)
                    throw error
                }
            return text.textBlocks.flatMap { it.lines }.mapNotNull { line ->
                val box = line.boundingBox ?: return@mapNotNull null
                TextLine(
                    text = line.text,
                    left = box.left.toDouble() / bitmap.width,
                    top = (from + box.top.toDouble()) / bitmap.height,
                    right = box.right.toDouble() / bitmap.width,
                    bottom = (from + box.bottom.toDouble()) / bitmap.height,
                    confidence = line.confidence.toDouble(),
                )
            }
        } finally {
            // Otherwise the model still reads it.
            if (reading?.isComplete != false) {
                if (part !== bitmap) part.recycle()
                bitmap.recycle()
            }
        }
    }
}
