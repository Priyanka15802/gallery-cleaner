package app.shuddhify.engine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.util.Size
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
    if (uri.isStill) openStill(context, uri, scaleOf)?.let(::onWhite) else openFile(context, uri, scaleOf)

private fun openFile(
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

private const val STILL = "still="

/** Not a file, but a still picture of a video, as `stillOf` in `video_look.dart` writes it. */
internal val Uri.isStill get() = fragment?.startsWith(STILL) ?: false

/** The larger side of the preview that is asked for. The phone keeps no larger one. */
private const val PREVIEW_SIDE = 1024

/** How much earlier to try when there is no picture at the wished place, in microseconds. */
private const val STEP_BACK = 500_000L

/**
 * A picture from the video, or the preview that the phone keeps of it. Nothing is written to a
 * file. Null when the video is gone, damaged, or in a format that the phone does not play.
 */
private fun openStill(
    context: Context,
    uri: Uri,
    scaleOf: (Int, Int) -> Double,
): Bitmap? {
    val video = uri.buildUpon().fragment(null).build()
    val place = uri.fragment!!.removePrefix(STILL).toDoubleOrNull()
    if (place == null) {
        val preview =
            try {
                context.contentResolver.loadThumbnail(video, Size(PREVIEW_SIDE, PREVIEW_SIDE), null)
            } catch (_: IOException) {
                return null
            }
        val scale = scaleOf(preview.width, preview.height)
        if (scale >= 1) return preview
        val width = (preview.width * scale).roundToInt().coerceAtLeast(1)
        val height = (preview.height * scale).roundToInt().coerceAtLeast(1)
        return Bitmap.createScaledBitmap(preview, width, height, true).also {
            if (it !== preview) preview.recycle()
        }
    }
    return MediaMetadataRetriever().use { reader ->
        try {
            reader.setDataSource(context, video)
            picture(reader, place, scaleOf)
        } catch (_: RuntimeException) {
            // This is how the reader says that it cannot read the file.
            null
        }
    }
}

/**
 * The picture that is shown at [place], from 0 to 1. Never the nearest one that is easy to read:
 * a short video often has only one of those, at the beginning, and its end would never be seen.
 */
private fun picture(
    reader: MediaMetadataRetriever,
    place: Double,
    scaleOf: (Int, Int) -> Double,
): Bitmap? {
    fun number(key: Int) = reader.extractMetadata(key)?.toLongOrNull() ?: 0

    val length = number(MediaMetadataRetriever.METADATA_KEY_DURATION) * 1000
    val turned = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION) % 180 != 0L
    val across = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH).toInt()
    val down = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT).toInt()
    if (length <= 0 || across <= 0 || down <= 0) return null
    val width = if (turned) down else across
    val height = if (turned) across else down
    val scale = scaleOf(width, height)

    fun at(time: Long): Bitmap? =
        if (scale < 1) {
            reader.getScaledFrameAtTime(
                time,
                MediaMetadataRetriever.OPTION_CLOSEST,
                (width * scale).roundToInt().coerceAtLeast(1),
                (height * scale).roundToInt().coerceAtLeast(1),
            )
        } else {
            reader.getFrameAtTime(time, MediaMetadataRetriever.OPTION_CLOSEST)
        }

    val time = (length * place).toLong()
    // Sound can go on after the last picture.
    return at(time) ?: at((time - STEP_BACK).coerceAtLeast(0))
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
