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
        callback: (Result<List<TextLine>?>) -> Unit,
    ) {
        workers.execute {
            val result =
                runCatching {
                    openImage(context, Uri.parse(uri)) { width, height ->
                        sqrt(maxPixels.toDouble() / width / height)
                    }?.let { read(it, recognizer(reader)) }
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
    ): List<TextLine> {
        try {
            // ML Kit refuses anything smaller, and no words fit in it.
            if (bitmap.width < SMALLEST_SIDE || bitmap.height < SMALLEST_SIDE) return emptyList()
            val text = Tasks.await(recognizer.process(InputImage.fromBitmap(bitmap, 0)))
            return text.textBlocks.flatMap { it.lines }.mapNotNull { line ->
                val box = line.boundingBox ?: return@mapNotNull null
                TextLine(
                    text = line.text,
                    left = box.left.toDouble() / bitmap.width,
                    top = box.top.toDouble() / bitmap.height,
                    right = box.right.toDouble() / bitmap.width,
                    bottom = box.bottom.toDouble() / bitmap.height,
                )
            }
        } finally {
            bitmap.recycle()
        }
    }
}
