package app.shuddhify.engine

import android.content.ContentResolver
import android.content.Context
import android.graphics.Bitmap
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
                            if (!probed && max(it.width, it.height) > 1000) probe(it)
                            PeopleRow(
                                faces = faces(it, FaceDetectorOptions.PERFORMANCE_MODE_ACCURATE, smallestFace.toFloat()),
                                person = people.look(it),
                            )
                        }
                    } finally {
                        bitmap?.recycle()
                    }
                }
            main.post { callback(result) }
        }
    }

    private var probed = false

    private fun probe(image: Bitmap) {
        probed = true

        fun say(what: String) {
            Runtime.getRuntime().gc()
            Thread.sleep(700)
            val heap = android.os.Debug.getNativeHeapAllocatedSize() / 1000000
            val info = android.os.Debug.MemoryInfo().also { android.os.Debug.getMemoryInfo(it) }
            android.util.Log.i("MEMTRY", "$what: native $heap MB, pss ${info.totalPss / 1000} MB")
        }
        say("start ${image.width}x${image.height}")
        for (pack in listOf(true, false)) {
            val model = PeopleModel(context, pack)
            model.look(image)
            val from = System.nanoTime()
            repeat(5) { model.look(image) }
            say("people pack=$pack, ${(System.nanoTime() - from) / 5000000} ms")
            model.close()
            say("people closed")
        }
        for (mode in listOf(1, 2)) {
            for (side in listOf(1600, 1280, 1024)) {
                for (least in listOf(0.025f, 0.05f, 0.1f)) {
                    val scale = minOf(1.0, side.toDouble() / max(image.width, image.height))
                    val small =
                        Bitmap.createScaledBitmap(
                            image,
                            (image.width * scale).toInt(),
                            (image.height * scale).toInt(),
                            true,
                        )
                    val options = FaceDetectorOptions.Builder().setPerformanceMode(mode).setMinFaceSize(least).build()
                    val finder = FaceDetection.getClient(options)
                    Tasks.await(finder.process(InputImage.fromBitmap(small, 0)))
                    val from = System.nanoTime()
                    repeat(3) { Tasks.await(finder.process(InputImage.fromBitmap(small, 0))) }
                    say("faces mode=$mode side=$side least=$least, ${(System.nanoTime() - from) / 3000000} ms")
                    finder.close()
                    say("faces closed")
                }
            }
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
            faces = faces(bitmap, FaceDetectorOptions.PERFORMANCE_MODE_FAST, smallestFace)
            val preview = shrink(bitmap, previewSide)
            previewWidth = preview.width
            previewHeight = preview.height
            pixels = ByteBuffer.allocate(previewWidth * previewHeight * 4)
            preview.copyPixelsToBuffer(pixels)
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
}
