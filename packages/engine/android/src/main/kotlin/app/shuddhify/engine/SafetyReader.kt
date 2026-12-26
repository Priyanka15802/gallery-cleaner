package app.shuddhify.engine

import android.content.ContentResolver
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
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

    // The second look takes far more memory than the first, so only one image at a time.
    private val closer = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val people = PeopleModel(context)

    // ML Kit's accurate mode keeps memory for every shape of picture it has seen, over 200 MB in
    // all. So it always gets this one square.
    private val square by lazy { Bitmap.createBitmap(SQUARE, SQUARE, Bitmap.Config.ARGB_8888) }

    // The same for the quick look. One for each worker, by its side.
    private val quickSquares = ThreadLocal.withInitial { mutableMapOf<Int, Bitmap>() }
    private val detectors = mutableMapOf<Pair<Int, Float>, FaceDetector>()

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

    override fun findPeople(
        uri: String,
        side: Long,
        smallestFace: Double,
        callback: (Result<PeopleRow?>) -> Unit,
    ) {
        closer.execute {
            val result =
                runCatching {
                    val bitmap =
                        openImage(context, Uri.parse(uri)) { width, height ->
                            side.toDouble() / max(width, height)
                        }
                    try {
                        bitmap?.let {
                            var found = closeFaces(it, whole(it), smallestFace.toFloat())
                            // The parts are larger than the whole, and may show a face that was too small.
                            for (part in parts(it)) {
                                if (found.isNotEmpty()) break
                                found = closeFaces(it, part, smallestFace.toFloat())
                            }
                            PeopleRow(faces = found, person = people.look(it))
                        }
                    } finally {
                        bitmap?.recycle()
                    }
                }
            main.post { callback(result) }
        }
    }

    fun close() {
        workers.shutdownNow()
        closer.shutdownNow()
        people.close()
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
        val bitmap =
            openImage(context, uri) { width, height -> faceSide.toDouble() / max(width, height) }
                ?: return null
        val faces: List<FaceBox>
        val previewWidth: Int
        val previewHeight: Int
        val pixels: ByteBuffer
        try {
            faces = quickFaces(bitmap, faceSide, smallestFace)
            val preview = shrink(bitmap, previewSide)
            previewWidth = preview.width
            previewHeight = preview.height
            pixels = ByteBuffer.allocate(previewWidth * previewHeight * 4)
            preview.copyPixelsToBuffer(pixels)
            if (preview !== bitmap) preview.recycle()
        } finally {
            // About four megabytes. A phone with little memory needs them back at once.
            bitmap.recycle()
        }
        val exif = cameraDetails(uri)
        return SafetyRow(
            isFavourite = favourite,
            cameraMake = exif?.getAttribute(ExifInterface.TAG_MAKE),
            cameraModel = exif?.getAttribute(ExifInterface.TAG_MODEL),
            hasExposure =
                exif?.getAttribute(ExifInterface.TAG_EXPOSURE_TIME) != null ||
                    exif?.getAttribute(ExifInterface.TAG_F_NUMBER) != null,
            faces = faces,
            previewWidth = previewWidth.toLong(),
            previewHeight = previewHeight.toLong(),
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

    private fun faces(
        bitmap: Bitmap,
        mode: Int,
        smallestFace: Float,
    ): List<FaceBox> {
        // ML Kit refuses anything smaller.
        if (bitmap.width < SMALLEST_SIDE || bitmap.height < SMALLEST_SIDE) return emptyList()
        val found = Tasks.await(detector(mode, smallestFace).process(InputImage.fromBitmap(bitmap, 0)))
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

    /** The quick search on the whole image, which is no larger than [side]. */
    private fun quickFaces(
        image: Bitmap,
        side: Int,
        smallestFace: Float,
    ): List<FaceBox> {
        // No face can be told in so few pixels, and the search takes as long as for a large image.
        if (image.width < SMALLEST_SIDE || image.height < SMALLEST_SIDE) return emptyList()
        val square =
            quickSquares.get()!!.getOrPut(side) {
                Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
            }
        Canvas(square).apply {
            drawColor(Color.GRAY)
            drawBitmap(image, 0f, 0f, null)
        }
        return faces(square, FaceDetectorOptions.PERFORMANCE_MODE_FAST, smallestFace).map {
            FaceBox(
                left = it.left * side / image.width,
                top = it.top * side / image.height,
                right = it.right * side / image.width,
                bottom = it.bottom * side / image.height,
            )
        }
    }

    private fun whole(image: Bitmap) = Rect(0, 0, image.width, image.height)

    /** Four squares that overlap in the middle, so that a face on an edge is whole in one of them. */
    private fun parts(image: Bitmap): List<Rect> {
        val side = (max(image.width, image.height) * PART).roundToInt()
        val width = minOf(side, image.width)
        val height = minOf(side, image.height)
        return listOf(0, image.height - height)
            .distinct()
            .flatMap { top ->
                listOf(0, image.width - width).distinct().map { left -> Rect(left, top, left + width, top + height) }
            }
    }

    /** The accurate search in one part of the image. The places are those on the whole image. */
    private fun closeFaces(
        image: Bitmap,
        part: Rect,
        smallestFace: Float,
    ): List<FaceBox> {
        val scale = SQUARE.toDouble() / max(part.width(), part.height())
        val place = Rect(0, 0, (part.width() * scale).roundToInt(), (part.height() * scale).roundToInt())
        Canvas(square).apply {
            drawColor(Color.GRAY)
            drawBitmap(image, part, place, Paint(Paint.FILTER_BITMAP_FLAG))
        }
        return faces(square, FaceDetectorOptions.PERFORMANCE_MODE_ACCURATE, smallestFace).map {
            FaceBox(
                left = (part.left + it.left * SQUARE / scale) / image.width,
                top = (part.top + it.top * SQUARE / scale) / image.height,
                right = (part.left + it.right * SQUARE / scale) / image.width,
                bottom = (part.top + it.bottom * SQUARE / scale) / image.height,
            )
        }
    }

    private fun detector(
        mode: Int,
        smallestFace: Float,
    ): FaceDetector =
        synchronized(detectors) {
            detectors.getOrPut(mode to smallestFace) {
                FaceDetection.getClient(
                    FaceDetectorOptions
                        .Builder()
                        .setPerformanceMode(mode)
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
            small = scaled(small, small.width / 2, small.height / 2, bitmap)
        }
        val scale = side.toDouble() / max(small.width, small.height)
        if (scale >= 1) return small
        return scaled(
            small,
            (small.width * scale).roundToInt().coerceAtLeast(1),
            (small.height * scale).roundToInt().coerceAtLeast(1),
            bitmap,
        )
    }

    private companion object {
        /** The side of the picture that the accurate search for faces gets. Its memory grows with it. */
        const val SQUARE = 768

        /** How much of the longer side each of the four parts shows. */
        const val PART = 0.6
    }
}
