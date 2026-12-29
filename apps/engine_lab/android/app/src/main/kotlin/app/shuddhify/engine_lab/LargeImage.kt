package app.shuddhify.engine_lab

import android.content.ContentResolver
import android.content.ContentUris
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ImageDecoder
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import kotlin.math.roundToInt

/**
 * One image from its own file, for the owner's exam (B66). Android's previews, which the engine
 * shows, are too small to read a card on a whole screen. Lab app only, never in the app.
 */
internal object LargeImage {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    fun listen(
        messenger: BinaryMessenger,
        resolver: ContentResolver,
    ) {
        MethodChannel(messenger, "lab/image").setMethodCallHandler { call, result ->
            val id = call.argument<String>("id")?.toLongOrNull()
            val side = call.argument<Int>("side")
            if (call.method != "large" || id == null || side == null) {
                return@setMethodCallHandler result.notImplemented()
            }
            worker.execute {
                val answer = runCatching { read(resolver, id, side) }
                main.post {
                    answer.fold(
                        { result.success(it) },
                        { result.error("failed", it.toString(), null) },
                    )
                }
            }
        }
    }

    /** As JPEG, upright, on white, its longer side at most [side]. */
    private fun read(
        resolver: ContentResolver,
        id: Long,
        side: Int,
    ): ByteArray {
        val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
        val decoded =
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(resolver, uri)) { decoder, info, _ ->
                val scale = side.toDouble() / maxOf(info.size.width, info.size.height)
                if (scale < 1) {
                    decoder.setTargetSize(
                        (info.size.width * scale).roundToInt().coerceAtLeast(1),
                        (info.size.height * scale).roundToInt().coerceAtLeast(1),
                    )
                }
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
        val opaque = if (decoded.hasAlpha()) onWhite(decoded) else decoded
        try {
            return ByteArrayOutputStream().use {
                opaque.compress(Bitmap.CompressFormat.JPEG, 90, it)
                it.toByteArray()
            }
        } finally {
            opaque.recycle()
        }
    }

    private fun onWhite(bitmap: Bitmap): Bitmap {
        val opaque = Bitmap.createBitmap(bitmap.width, bitmap.height, Bitmap.Config.ARGB_8888)
        Canvas(opaque).apply {
            drawColor(Color.WHITE)
            drawBitmap(bitmap, 0f, 0f, null)
        }
        bitmap.recycle()
        return opaque
    }
}
