package app.shuddhify.engine

import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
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
    // Two threads, so that one image can be opened while another is being read.
    private val workers = Executors.newFixedThreadPool(8)
    private val main = Handler(Looper.getMainLooper())
    private val recognizers =
        List(4) {
            lazy {
                TextRecognition.getClient(
                    DevanagariTextRecognizerOptions.Builder().setExecutor(Executors.newSingleThreadExecutor()).build(),
                )
            }
        }
    private val free = List(5) { n -> java.util.concurrent.ArrayBlockingQueue<Int>(4).apply { (0 until n).forEach { add(it) } } }

    override fun readText(
        uri: String,
        maxPixels: Long,
        callback: (Result<List<TextLine>?>) -> Unit,
    ) {
        workers.execute {
            val result =
                runCatching {
                    // Trial only: the last digit says how many readers.
                    val start = System.nanoTime()
                    val bitmap =
                        openImage(context, Uri.parse(uri)) { width, height ->
                            sqrt((maxPixels / 10 * 10).toDouble() / width / height)
                        }
                    val opened = System.nanoTime()
                    val queue = free[(maxPixels % 10).toInt().coerceAtLeast(1)]
                    val mine = queue.take()
                    val began = System.nanoTime()
                    val lines =
                        try {
                            bitmap?.let { read(it, recognizers[mine].value) }
                        } finally {
                            queue.put(mine)
                        }
                    val done = System.nanoTime()
                    android.util.Log.i(
                        "TRIAL",
                        "$maxPixels $mine open ${(opened - start) / 1000} read ${(done - began) / 1000} lines ${lines?.size} ${uri.substringAfterLast('/')}",
                    )
                    lines
                }
            main.post { callback(result) }
        }
    }

    fun close() {
        workers.shutdownNow()
        recognizers.filter { it.isInitialized() }.forEach { it.value.close() }
    }

    private fun read(bitmap: Bitmap, recognizer: com.google.mlkit.vision.text.TextRecognizer): List<TextLine> {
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
