package app.shuddhify.engine

import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
import java.util.concurrent.Executors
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
        workers.execute {
            val result =
                runCatching {
                    openImage(context, Uri.parse(uri)) { width, height ->
                        sqrt(maxPixels.toDouble() / width / height)
                    }?.let { read(it, recognizer(reader), top, bottom) }
                }
            main.post { callback(result) }
        }
    }

    fun close() {
        workers.shutdownNow()
        synchronized(recognizers) {
            recognizers.values.forEach { it.close() }
            recognizers.clear()
        }
    }

    private fun recognizer(reader: Long): TextRecognizer =
        synchronized(recognizers) { recognizers.getOrPut(reader) { Recognizer() }.client }

    private fun read(
        bitmap: Bitmap,
        recognizer: TextRecognizer,
        top: Double,
        bottom: Double,
    ): List<TextLine> {
        val from = (bitmap.height * top).roundToInt().coerceIn(0, bitmap.height - 1)
        val to = (bitmap.height * bottom).roundToInt().coerceIn(from + 1, bitmap.height)
        // The same image when it is all of it.
        val part = Bitmap.createBitmap(bitmap, 0, from, bitmap.width, to - from)
        try {
            // ML Kit refuses anything smaller, and no words fit in it.
            if (part.width < SMALLEST_SIDE || part.height < SMALLEST_SIDE) return emptyList()
            val text = Tasks.await(recognizer.process(InputImage.fromBitmap(part, 0)))
            return text.textBlocks.flatMap { it.lines }.mapNotNull { line ->
                val box = line.boundingBox ?: return@mapNotNull null
                TextLine(
                    text = line.text,
                    left = box.left.toDouble() / bitmap.width,
                    top = (from + box.top.toDouble()) / bitmap.height,
                    right = box.right.toDouble() / bitmap.width,
                    bottom = (from + box.bottom.toDouble()) / bitmap.height,
                    confidence = line.confidence.toDouble(),
                    language = line.recognizedLanguage,
                )
            }
        } finally {
            if (part !== bitmap) part.recycle()
            bitmap.recycle()
        }
    }
}
