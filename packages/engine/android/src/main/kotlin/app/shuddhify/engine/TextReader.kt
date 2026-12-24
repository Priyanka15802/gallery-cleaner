package app.shuddhify.engine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.net.Uri
import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.io.IOException
import java.util.concurrent.Executors
import kotlin.math.sqrt

/** Reads the words on an image with the models inside the app. Nothing is downloaded. */
internal class TextReader(
    private val context: Context,
) : TextApi {
    // Two threads, so that one image can be opened while another is being read.
    private val workers = Executors.newFixedThreadPool(2)
    private val main = Handler(Looper.getMainLooper())
    private val recognizers = mutableMapOf<TextScript, TextRecognizer>()

    override fun readText(
        uri: String,
        maxPixels: Long,
        script: TextScript,
        callback: (Result<List<TextLine>?>) -> Unit,
    ) {
        workers.execute {
            val result = runCatching { open(uri, maxPixels)?.let { read(it, script) } }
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

    /** Null when the image is gone or damaged. Turns it upright by itself. */
    private fun open(
        uri: String,
        maxPixels: Long,
    ): Bitmap? =
        try {
            ImageDecoder.decodeBitmap(
                ImageDecoder.createSource(context.contentResolver, Uri.parse(uri)),
            ) { decoder, info, _ ->
                val pixels = info.size.width.toDouble() * info.size.height
                if (pixels > maxPixels) {
                    val scale = sqrt(maxPixels / pixels)
                    decoder.setTargetSize(
                        (info.size.width * scale).toInt().coerceAtLeast(1),
                        (info.size.height * scale).toInt().coerceAtLeast(1),
                    )
                }
                // ML Kit reads ordinary memory and ordinary colours.
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                decoder.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
            }
        } catch (_: IOException) {
            null
        }

    private fun read(
        bitmap: Bitmap,
        script: TextScript,
    ): List<TextLine> {
        try {
            // ML Kit refuses anything smaller, and no words fit in it.
            if (bitmap.width < SMALLEST_SIDE || bitmap.height < SMALLEST_SIDE) return emptyList()
            val text = Tasks.await(recognizer(script).process(InputImage.fromBitmap(bitmap, 0)))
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

    private fun recognizer(script: TextScript): TextRecognizer =
        synchronized(recognizers) {
            recognizers.getOrPut(script) {
                TextRecognition.getClient(
                    when (script) {
                        TextScript.LATIN -> TextRecognizerOptions.DEFAULT_OPTIONS
                        TextScript.DEVANAGARI -> DevanagariTextRecognizerOptions.Builder().build()
                    },
                )
            }
        }

    private companion object {
        const val SMALLEST_SIDE = 32
    }
}
