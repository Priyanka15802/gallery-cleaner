package app.shuddhify.engine

import android.content.ContentResolver
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.media.ExifInterface
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetector
import com.google.mlkit.vision.face.FaceDetectorOptions
import java.io.IOException
import java.nio.ByteBuffer
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.roundToInt

/** Collects what the guards need to know. The model is inside the app, so nothing is downloaded. */
internal class SafetyReader(
    private val context: Context,
) : SafetyApi {
    // Two threads, so that one image can be opened while another is being looked at.
    private val workers = Executors.newFixedThreadPool(2)
    private val main = Handler(Looper.getMainLooper())
    private val detectors = mutableMapOf<Float, FaceDetector>()

    override fun inspect(
        uri: String,
        faceSide: Long,
        smallestFace: Double,
        previewSide: Long,
        callback: (Result<SafetyRow?>) -> Unit,
    ) {
        workers.execute {
            val result =
                runCatching {
                    look(Uri.parse(uri), faceSide.toInt(), smallestFace.toFloat(), previewSide.toInt())
                }
            main.post { callback(result) }
        }
    }

    fun close() {
        workers.shutdownNow()
        synchronized(detectors) {
            detectors.values.forEach { it.close() }
            detectors.clear()
        }
    }

    private fun look(
        uri: Uri,
        faceSide: Int,
        smallestFace: Float,
        previewSide: Int,
    ): SafetyRow? {
        val favourite = isFavourite(uri) ?: return null
        val bitmap = open(uri, faceSide) ?: return null
        val faces = faces(bitmap, smallestFace)
        val exif = cameraDetails(uri)
        val preview = shrink(bitmap, previewSide)
        val pixels = ByteBuffer.allocate(preview.width * preview.height * 4)
        preview.copyPixelsToBuffer(pixels)
        return SafetyRow(
            isFavourite = favourite,
            cameraMake = exif?.getAttribute(ExifInterface.TAG_MAKE),
            cameraModel = exif?.getAttribute(ExifInterface.TAG_MODEL),
            hasExposure =
                exif?.getAttribute(ExifInterface.TAG_EXPOSURE_TIME) != null ||
                    exif?.getAttribute(ExifInterface.TAG_F_NUMBER) != null,
            faces = faces,
            previewWidth = preview.width.toLong(),
            previewHeight = preview.height.toLong(),
            previewRgba = pixels.array(),
        )
    }

    /** Null when the gallery no longer has the image. */
    private fun isFavourite(uri: Uri): Boolean? {
        if (uri.scheme != ContentResolver.SCHEME_CONTENT) return false
        val columns = arrayOf(MediaStore.MediaColumns.IS_FAVORITE)
        val cursor =
            context.contentResolver.query(uri, columns, null, null)
                ?: throw IOException("The phone's image library did not answer.")
        return cursor.use { if (it.moveToFirst()) it.getInt(0) == 1 else null }
    }

    private fun cameraDetails(uri: Uri): ExifInterface? =
        try {
            context.contentResolver.openInputStream(uri)?.use { ExifInterface(it) }
        } catch (_: IOException) {
            // Not a kind of file that carries them.
            null
        }

    /** Null when the image is gone or damaged. Turns it upright by itself. */
    private fun open(
        uri: Uri,
        side: Int,
    ): Bitmap? =
        try {
            val source = ImageDecoder.createSource(context.contentResolver, uri)
            val decoded =
                ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                    val scale = side.toDouble() / max(info.size.width, info.size.height)
                    if (scale < 1) {
                        decoder.setTargetSize(
                            (info.size.width * scale).roundToInt().coerceAtLeast(1),
                            (info.size.height * scale).roundToInt().coerceAtLeast(1),
                        )
                    }
                    // ML Kit reads ordinary memory and ordinary colours.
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
        return opaque
    }

    private fun faces(
        bitmap: Bitmap,
        smallestFace: Float,
    ): List<FaceBox> {
        // ML Kit refuses anything smaller.
        if (bitmap.width < SMALLEST_SIDE || bitmap.height < SMALLEST_SIDE) return emptyList()
        val found = Tasks.await(detector(smallestFace).process(InputImage.fromBitmap(bitmap, 0)))
        return found.map {
            val box = it.boundingBox
            FaceBox(
                left = box.left.toDouble() / bitmap.width,
                top = box.top.toDouble() / bitmap.height,
                right = box.right.toDouble() / bitmap.width,
                bottom = box.bottom.toDouble() / bitmap.height,
            )
        }
    }

    private fun detector(smallestFace: Float): FaceDetector =
        synchronized(detectors) {
            detectors.getOrPut(smallestFace) {
                FaceDetection.getClient(
                    FaceDetectorOptions
                        .Builder()
                        .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_FAST)
                        .setMinFaceSize(smallestFace)
                        .build(),
                )
            }
        }

    /** Halves first, so that thin lines of text fade instead of breaking up. */
    private fun shrink(
        bitmap: Bitmap,
        side: Int,
    ): Bitmap {
        var small = bitmap
        while (max(small.width, small.height) >= side * 2 && minOf(small.width, small.height) >= 2) {
            small = Bitmap.createScaledBitmap(small, small.width / 2, small.height / 2, true)
        }
        val scale = side.toDouble() / max(small.width, small.height)
        if (scale >= 1) return small
        return Bitmap.createScaledBitmap(
            small,
            (small.width * scale).roundToInt().coerceAtLeast(1),
            (small.height * scale).roundToInt().coerceAtLeast(1),
            true,
        )
    }

    private companion object {
        const val SMALLEST_SIDE = 32
    }
}
