package app.shuddhify.engine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.net.Uri
import java.io.IOException
import kotlin.math.roundToInt

/** ML Kit refuses an image with a shorter side than this. */
internal const val SMALLEST_SIDE = 32

/**
 * The image upright, on white, in the kind of pixels that ML Kit reads. [scaleOf] gets the width
 * and the height, and only an answer below 1 changes the size. Null when the image is gone or
 * damaged.
 */
internal fun openImage(
    context: Context,
    uri: Uri,
    scaleOf: (Int, Int) -> Double,
): Bitmap? =
    try {
        val source = ImageDecoder.createSource(context.contentResolver, uri)
        val decoded =
            ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                val scale = scaleOf(info.size.width, info.size.height)
                if (scale < 1) {
                    decoder.setTargetSize(
                        (info.size.width * scale).roundToInt().coerceAtLeast(1),
                        (info.size.height * scale).roundToInt().coerceAtLeast(1),
                    )
                }
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                decoder.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
            }
        onWhite(decoded)
    } catch (_: IOException) {
        null
    }

/** See-through parts become white, and every pixel takes four bytes. */
private fun onWhite(bitmap: Bitmap): Bitmap {
    if (!bitmap.hasAlpha() && bitmap.config == Bitmap.Config.ARGB_8888) return bitmap
    val opaque = Bitmap.createBitmap(bitmap.width, bitmap.height, Bitmap.Config.ARGB_8888)
    Canvas(opaque).apply {
        drawColor(Color.WHITE)
        drawBitmap(bitmap, 0f, 0f, null)
    }
    bitmap.recycle()
    return opaque
}

/** Gives the memory of the step before back at once, but never that of the image itself. */
internal fun scaled(
    from: Bitmap,
    width: Int,
    height: Int,
    image: Bitmap,
): Bitmap {
    val result = Bitmap.createScaledBitmap(from, width, height, true)
    if (from !== image && from !== result) from.recycle()
    return result
}
