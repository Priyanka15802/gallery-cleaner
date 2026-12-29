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
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetector
import com.google.mlkit.vision.face.FaceDetectorOptions
import java.io.IOException
import java.nio.ByteBuffer
import java.util.concurrent.Executors
import java.util.concurrent.TimeoutException
import kotlin.concurrent.thread
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sqrt

/** Collects what the guards need to know. The model is inside the app, so nothing is downloaded. */
internal class SafetyReader(
    private val context: Context,
) : SafetyApi {
    // As many as Dart asks for at once, so that an image that never opens holds up no other.
    private val workers = Executors.newCachedThreadPool()

    // The second look takes far more memory than the first, so only one image at a time.
    private val closer = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val people = PeopleModel(context)

    // ML Kit's accurate mode keeps memory for every shape of picture it has seen, over 200 MB in
    // all. So it always gets this one square.
    private var square: Bitmap? = null

    // The same for the quick look. One for each worker, by its side.
    private val quickSquares = ThreadLocal.withInitial { mutableMapOf<Int, Bitmap>() }
    private val detectors = mutableMapOf<Pair<Int, Float>, Detector>()
    private val idle = WhenIdle(main, ::letGo)

    @Volatile private var isClosed = false

    private class Detector(
        mode: Int,
        smallestFace: Float,
    ) {
        // As in TextReader: with a thread of its own it is not the one that got stuck.
        private val thread = Executors.newSingleThreadExecutor()
        val client: FaceDetector =
            FaceDetection.getClient(
                FaceDetectorOptions
                    .Builder()
                    .setPerformanceMode(mode)
                    .setMinFaceSize(smallestFace)
                    .setExecutor(thread)
                    .build(),
            )

        fun close() {
            client.close()
            thread.shutdown()
        }
    }

    override fun inspect(
        uri: String,
        faceSide: Long,
        smallestFace: Double,
        previewSide: Long,
        callback: (Result<SafetyRow?>) -> Unit,
    ) {
        idle.begins()
        workers.execute {
            val result =
                runCatching {
                    look(Uri.parse(uri), faceSide.toInt(), smallestFace.toFloat(), previewSide.toInt())
                }
            main.post {
                idle.ends()
                callback(result)
            }
        }
    }

    override fun findPeople(
        uri: String,
        side: Long,
        smallestFace: Double,
        facePart: Double,
        personPart: Double,
        callback: (Result<PeopleRow?>) -> Unit,
    ) {
        idle.begins()
        closer.execute {
            val result =
                runCatching {
                    val bitmap =
                        openImage(context, Uri.parse(uri)) { width, height ->
                            closerScale(width, height, side.toDouble())
                        }
                    try {
                        bitmap?.let { lookCloser(it, smallestFace.toFloat(), facePart, personPart) }
                    } finally {
                        bitmap?.recycle()
                    }
                }
            main.post {
                idle.ends()
                callback(result)
            }
        }
    }

    private fun lookCloser(
        image: Bitmap,
        smallestFace: Float,
        facePart: Double,
        personPart: Double,
    ): PeopleRow {
        var found = closeFaces(image, whole(image), smallestFace)
        // The parts are larger than the whole, and may show a face that was too small.
        for (part in parts(image, facePart)) {
            if (found.isNotEmpty()) break
            found = closeFaces(image, part, smallestFace)
        }
        val inParts = if (found.isEmpty()) parts(image, personPart) else emptyList()
        return PeopleRow(
            faces = found,
            person = people.look(image, whole(image)),
            personInPart = inParts.maxOfOrNull { people.look(image, it) } ?: 0.0,
        )
    }

    /**
     * A panorama that is reduced like any other photo leaves nothing of the people on it. So its
     * shorter side counts as well, as long as it takes no more memory than a square photo.
     */
    private fun closerScale(
        width: Int,
        height: Int,
        side: Double,
    ): Double {
        val long = max(width, height).toDouble()
        val short = minOf(width, height).toDouble()
        return side / minOf(long, max(short * 2, sqrt(long * short)))
    }

    /** Trial only. Says for one image after another what each step costs with nothing beside it. */
    fun trial(part: Int) =
        thread {
            fun say(text: String) = android.util.Log.i("COST", text)
            val clock = { android.os.SystemClock.elapsedRealtimeNanos() / 1e6 }
            fun memory() =
                java.io.File("/proc/self/smaps_rollup").readLines()
                    .first { it.startsWith("Pss:") }.filter { it.isDigit() }.toInt() / 1024
            try {
                val text = TextReader(context)
                val models =
                    linkedMapOf(
                        "plain2" to PeopleModel(context, 2, false),
                        "plain4" to PeopleModel(context, 4, false),
                        "quick1" to PeopleModel(context, 1, true),
                        "quick2" to PeopleModel(context, 2, true),
                        "quick4" to PeopleModel(context, 4, true),
                    )
                val blank = Bitmap.createBitmap(640, 640, Bitmap.Config.ARGB_8888)
                for ((name, model) in models) {
                    System.gc()
                    Thread.sleep(500)
                    val before = memory()
                    repeat(3) { model.look(blank, whole(blank)) }
                    System.gc()
                    Thread.sleep(500)
                    say("memory $name ${memory() - before} MB")
                }
                val ids = mutableListOf<Pair<Long, String>>()
                val images = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                context.contentResolver.query(
                    images, arrayOf("_id", "_display_name", "relative_path"), null, null, "_id",
                )!!.use { while (it.moveToNext()) if (!it.getString(2).startsWith("DCIM")) ids += it.getLong(0) to it.getString(2) + it.getString(1) }
                for ((at, one) in ids.filterIndexed { i, one -> i % (if ("people" in one.second) 4 else 12) == part }.withIndex()) {
                    val uri = android.content.ContentUris.withAppendedId(images, one.first)
                    val row = mutableListOf<String>()
                    fun <T> cost(name: String, work: () -> T): T {
                        val from = clock()
                        val result = work()
                        row += "$name=%.1f".format(java.util.Locale.ROOT, clock() - from)
                        return result
                    }
                    try {
                        val small = cost("open512") { openImage(context, uri) { w, h -> 512.0 / max(w, h) } } ?: continue
                        val quick = cost("faces512") { quickFaces(small, 512, 0.05f) }
                        cost("preview") { shrink(small, 256) }
                        cost("details") { isFavourite(uri); cameraDetails(uri) }
                        val middle = cost("open800k") { openImage(context, uri) { w, h -> sqrt(800000.0 / w / h) } }!!
                        val middleSize = "${middle.width}x${middle.height}"
                        val lines = cost("words") { text.trial(middle) }
                        val large = cost("open1600") { openImage(context, uri) { w, h -> closerScale(w, h, 1600.0) } }!!
                        val close = cost("close0") { closeFaces(large, whole(large), 0.1f) }
                        var some = close
                        val pieces = parts(large, 0.5)
                        cost("closeParts") { for (part in pieces) if (some.isEmpty()) some = closeFaces(large, part, 0.1f) }
                        val people = listOf(whole(large)) + parts(large, 0.6)
                        for ((name, model) in models) {
                            val scores = cost(name) { people.map { model.look(large, it) } }
                            if (name != "plain4" && name != "quick1") row += "s_$name=" + scores.joinToString(",") { "%.3f".format(java.util.Locale.ROOT, it) }
                        }
                        row += "quick=${quick.size} close=${close.size} some=${some.size} parts=${pieces.size},${people.size}"
                        row += "size=$middleSize,${large.width}x${large.height} lines=${lines.first} letters=${lines.second}"
                        small.recycle()
                        large.recycle()
                    } catch (error: Exception) {
                        row += "error=${error.javaClass.simpleName}"
                    }
                    say("$at/${ids.size} ${row.joinToString(" ")} | ${one.second}")
                }
                say("finished")
            } catch (error: Throwable) {
                say("failed $error")
            }
        }

    fun close() {
        isClosed = true
        workers.shutdownNow()
        closer.shutdownNow()
        // Not on the main thread: the model for people may be at work, for seconds on a slow
        // phone, and another app of ours may just be opening.
        thread {
            letGoOfDetectors()
            people.close()
        }
    }

    /** Nobody is looking at an image now. */
    private fun letGo() {
        letGoOfDetectors()
        people.letGo()
    }

    private fun letGoOfDetectors() =
        synchronized(detectors) {
            detectors.values.forEach { it.close() }
            detectors.clear()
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
        val details = cameraDetails(uri)
        val exif = details.getOrNull()
        return SafetyRow(
            isFavourite = favourite,
            cameraMake = exif?.getAttribute(ExifInterface.TAG_MAKE),
            cameraModel = exif?.getAttribute(ExifInterface.TAG_MODEL),
            // Nobody knows, so it counts as a camera's photo, and those are never ticked.
            hasExposure = details.isFailure || hasExposure(exif),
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

    /** Null when there are none, and a failure when nobody knows. */
    private fun cameraDetails(uri: Uri): Result<ExifInterface?> =
        try {
            Result.success(context.contentResolver.openInputStream(uri)?.use { ExifInterface(it) })
        } catch (_: IOException) {
            // Not a kind of file that carries them.
            Result.success(null)
        } catch (error: SecurityException) {
            throw error
        } catch (error: RuntimeException) {
            // Android's own reader stumbles over some HEIC files. The photo itself has opened.
            Result.failure(error)
        }

    private fun hasExposure(exif: ExifInterface?): Boolean =
        exif?.getAttribute(ExifInterface.TAG_EXPOSURE_TIME) != null ||
            exif?.getAttribute(ExifInterface.TAG_F_NUMBER) != null

    private fun faces(
        bitmap: Bitmap,
        mode: Int,
        smallestFace: Float,
    ): List<FaceBox> {
        // ML Kit refuses anything smaller.
        if (bitmap.width < SMALLEST_SIDE || bitmap.height < SMALLEST_SIDE) return emptyList()
        val detector = detector(mode, smallestFace)
        val found =
            try {
                detector.client.process(InputImage.fromBitmap(bitmap, 0)).answer()
            } catch (error: TimeoutException) {
                giveUp(detector)
                throw error
            }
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
        val squares = quickSquares.get()!!
        val square =
            squares.getOrPut(side) {
                Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
            }
        Canvas(square).apply {
            drawColor(Color.GRAY)
            drawBitmap(image, 0f, 0f, null)
        }
        val found =
            try {
                faces(square, FaceDetectorOptions.PERFORMANCE_MODE_FAST, smallestFace)
            } catch (error: TimeoutException) {
                // The model may still look at this one.
                squares.clear()
                throw error
            }
        return found.map {
            FaceBox(
                left = it.left * side / image.width,
                top = it.top * side / image.height,
                right = it.right * side / image.width,
                bottom = it.bottom * side / image.height,
            )
        }
    }

    private fun whole(image: Bitmap) = Rect(0, 0, image.width, image.height)

    /**
     * Squares that together show the whole image, each with [share] of its longer side. On a long,
     * narrow image they are as high as it is wide, or the people on it would stay tiny.
     */
    private fun parts(
        image: Bitmap,
        share: Double,
    ): List<Rect> {
        val long = max(image.width, image.height)
        val short = minOf(image.width, image.height)
        val side = max(minOf(long * share, short.toDouble()), long * SMALLEST_PART).roundToInt()
        val width = minOf(side, image.width)
        val height = minOf(side, image.height)
        return starts(image.height, height).flatMap { top ->
            starts(image.width, width).map { left -> Rect(left, top, left + width, top + height) }
        }
    }

    /** Where parts of this [size] begin, so that someone on an edge is whole in one of them. */
    private fun starts(
        length: Int,
        size: Int,
    ): List<Int> {
        val steps = ceil((length - size) / (size * (1 - OVERLAP))).toInt()
        if (steps == 0) return listOf(0)
        return (0..steps).map { ((length - size).toDouble() * it / steps).roundToInt() }
    }

    /** The accurate search in one part of the image. The places are those on the whole image. */
    private fun closeFaces(
        image: Bitmap,
        part: Rect,
        smallestFace: Float,
    ): List<FaceBox> {
        val scale = SQUARE.toDouble() / max(part.width(), part.height())
        val place = Rect(0, 0, (part.width() * scale).roundToInt(), (part.height() * scale).roundToInt())
        val square =
            this.square
                ?: Bitmap.createBitmap(SQUARE, SQUARE, Bitmap.Config.ARGB_8888).also { this.square = it }
        Canvas(square).apply {
            drawColor(Color.GRAY)
            drawBitmap(image, part, place, Paint(Paint.FILTER_BITMAP_FLAG))
        }
        val found =
            try {
                faces(square, FaceDetectorOptions.PERFORMANCE_MODE_ACCURATE, smallestFace)
            } catch (error: TimeoutException) {
                this.square = null
                throw error
            }
        return found.map {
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
    ): Detector =
        synchronized(detectors) {
            check(!isClosed) { "The app is closed." }
            detectors.getOrPut(mode to smallestFace) { Detector(mode, smallestFace) }
        }

    /** One that does not answer would hold up every image after this one. */
    private fun giveUp(stuck: Detector) =
        synchronized(detectors) {
            if (detectors.values.remove(stuck)) stuck.close()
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

        /** How much of one part the next one shows again, at least. */
        const val OVERLAP = 0.25

        /** Keeps the number of parts small on an image that is extremely long. */
        const val SMALLEST_PART = 0.1
    }
}
