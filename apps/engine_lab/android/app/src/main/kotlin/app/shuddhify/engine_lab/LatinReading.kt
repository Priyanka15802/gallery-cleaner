package app.shuddhify.engine_lab

import android.graphics.ImageDecoder
import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * C43's experiment only: ML Kit's reader for Latin letters, which the engine does not have. The
 * engine reads with the one for Devanagari, which reads English letters less well. Lab app only,
 * never in the app.
 */
internal object LatinReading {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val reader by lazy {
        TextRecognition.getClient(TextRecognizerOptions.Builder().setExecutor(worker).build())
    }

    fun listen(messenger: BinaryMessenger) {
        MethodChannel(messenger, "lab/latin").setMethodCallHandler { call, result ->
            val path = call.argument<String>("path")
            val maxPixels = call.argument<Number>("maxPixels")?.toDouble() ?: 800000.0
            if (call.method != "read" || path == null) return@setMethodCallHandler result.notImplemented()
            Thread {
                val answer = runCatching { read(path, maxPixels) }
                main.post {
                    answer.fold(
                        { result.success(it) },
                        { result.error("failed", it.toString(), null) },
                    )
                }
            }.start()
        }
    }

    /** Each line as [text, confidence], from the top. */
    private fun read(
        path: String,
        maxPixels: Double,
    ): List<List<Any>> {
        val source = ImageDecoder.createSource(File(path))
        val bitmap =
            ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                val scale = sqrt(maxPixels / info.size.width / info.size.height)
                if (scale < 1) {
                    decoder.setTargetSize(
                        (info.size.width * scale).roundToInt().coerceAtLeast(1),
                        (info.size.height * scale).roundToInt().coerceAtLeast(1),
                    )
                }
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
        try {
            val text = Tasks.await(reader.process(InputImage.fromBitmap(bitmap, 0)), 60, TimeUnit.SECONDS)
            return text.textBlocks.flatMap { it.lines }.map { listOf(it.text, it.confidence.toDouble()) }
        } finally {
            bitmap.recycle()
        }
    }
}
