package app.shuddhify.engine

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import kotlin.coroutines.suspendCoroutine

/**
 * C43: reads the words on an image a second time, in other ways, for the few images that the
 * first reading could not decide. Dart decides which images and what the words then count for
 * (`lib/src/scan/second_reading.dart`). Both ways only change the picture and read it with the
 * engine's own reader, so no model is added. On the 1,500 drawn images of C37 they were among the
 * best (`docs/input/cards_trial.md`): light and dark turned round, because many cards have light
 * letters on a dark ground, and at each spot only the brightest of red, green and blue, because
 * gold and coloured letters then stand out from their ground. ML Kit's reader for Latin letters
 * found a little more, but it took about 120 MB more memory during a search.
 */
internal class SecondReading(
    private val text: TextReader,
) : SecondReadingApi {
    override suspend fun readAgain(
        id: String,
        way: ReadingWay,
    ): AgainReading? {
        var width = 0L
        var height = 0L
        val prepare: (Bitmap) -> Bitmap = { picture ->
            width = picture.width.toLong()
            height = picture.height.toLong()
            when (way) {
                ReadingWay.INVERTED -> inverted(picture)
                ReadingWay.BRIGHTEST -> brightest(picture)
            }
        }
        return suspendCoroutine { done ->
            text.readPrepared(id, MAX_PIXELS, prepare) { result ->
                done.resumeWith(result.map { lines -> lines?.let { reading(it, width, height) } })
            }
        }
    }

    private companion object {
        /** As the first reading (`text_reader.dart`). */
        const val MAX_PIXELS = 800000L

        /** The darkest and the lightest hundredth become black and white. */
        const val CUT = 0.01

        fun reading(
            lines: List<TextLine>,
            width: Long,
            height: Long,
        ) =
            AgainReading(
                lines =
                    lines.map {
                        AgainLine(
                            text = it.text,
                            confidence = it.confidence,
                            left = it.left,
                            top = it.top,
                            right = it.right,
                            bottom = it.bottom,
                        )
                    },
                hindiLines = emptyList(),
                areas = emptyList(),
                width = width,
                height = height,
            )

        /** Light into dark and dark into light. Lets go of [picture]. */
        fun inverted(picture: Bitmap): Bitmap {
            val turned = Bitmap.createBitmap(picture.width, picture.height, Bitmap.Config.ARGB_8888)
            val paint =
                Paint().apply {
                    colorFilter =
                        ColorMatrixColorFilter(
                            ColorMatrix(
                                floatArrayOf(
                                    -1f, 0f, 0f, 0f, 255f,
                                    0f, -1f, 0f, 0f, 255f,
                                    0f, 0f, -1f, 0f, 255f,
                                    0f, 0f, 0f, 1f, 0f,
                                ),
                            ),
                        )
                }
            Canvas(turned).drawBitmap(picture, 0f, 0f, paint)
            picture.recycle()
            return turned
        }

        /**
         * At each spot the brightest of red, green and blue, as grey, with the darkest and the
         * lightest hundredth stretched to black and white. Lets go of [picture], which may be
         * one that cannot be changed.
         */
        fun brightest(picture: Bitmap): Bitmap {
            val pixels = IntArray(picture.width * picture.height)
            picture.getPixels(pixels, 0, picture.width, 0, 0, picture.width, picture.height)
            val counts = IntArray(256)
            for (i in pixels.indices) {
                val p = pixels[i]
                val light = maxOf((p shr 16) and 0xff, (p shr 8) and 0xff, p and 0xff)
                pixels[i] = light
                counts[light]++
            }
            val cut = (pixels.size * CUT).toInt()
            var low = 0
            var seen = 0
            while (low < 255 && seen + counts[low] <= cut) seen += counts[low++]
            var high = 255
            seen = 0
            while (high > 0 && seen + counts[high] <= cut) seen += counts[high--]
            val span = (high - low).coerceAtLeast(1)
            for (i in pixels.indices) {
                val grey = ((pixels[i] - low) * 255 / span).coerceIn(0, 255)
                pixels[i] = (0xff shl 24) or (grey shl 16) or (grey shl 8) or grey
            }
            val grey = Bitmap.createBitmap(picture.width, picture.height, Bitmap.Config.ARGB_8888)
            grey.setPixels(pixels, 0, picture.width, 0, 0, picture.width, picture.height)
            picture.recycle()
            return grey
        }
    }
}
