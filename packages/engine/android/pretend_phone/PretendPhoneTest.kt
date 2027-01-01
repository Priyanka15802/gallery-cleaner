package app.shuddhify.engine

import android.app.job.JobParameters
import android.content.ContentResolver
import android.content.Context
import android.content.ContextWrapper
import android.content.res.AssetManager
import android.graphics.Bitmap
import android.graphics.Rect
import android.os.Handler
import com.google.mlkit.vision.face.FaceDetector
import com.google.mlkit.vision.text.TextRecognizer
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.setMain
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.tensorflow.lite.Interpreter
import sun.misc.Unsafe
import java.time.LocalDateTime
import java.time.ZoneId
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeoutException
import kotlin.concurrent.thread

/** The engine's own Kotlin on a pretend phone, see `run.sh`. */
@OptIn(ExperimentalCoroutinesApi::class)
class PretendPhoneTest {
    private val context: Context =
        object : ContextWrapper(null) {
            override fun getApplicationContext(): Context = this

            override fun getAssets(): AssetManager = AssetManager()

            override fun getContentResolver(): ContentResolver = ContentResolver()
        }

    @Before
    fun startAnew() {
        Dispatchers.setMain(UnconfinedTestDispatcher())
        Handler.startAnew()
        FlutterEngine.all.clear()
        Interpreter.open.set(0)
        FaceDetector.open.set(0)
        TextRecognizer.all.clear()
        TextRecognizer.firstIsStuck = false
    }

    /** What `lookCloser` in SafetyReader.kt does with the model for one image. */
    private fun lookAtOneImage(
        model: PeopleModel,
        hasBegun: CountDownLatch,
    ) = thread {
        val image = Bitmap.createBitmap(1600, 1200, Bitmap.Config.ARGB_8888)
        hasBegun.countDown()
        // An error is a fine end once the model is closed.
        runCatching { repeat(9) { model.look(image, Rect(0, 0, 960, 960)) } }
    }

    @Test
    fun `closing waits for one look at most, not for the whole image`() {
        val model = PeopleModel(context)
        val hasBegun = CountDownLatch(1)
        val worker = lookAtOneImage(model, hasBegun)
        hasBegun.await()
        Thread.sleep(Interpreter.ONE_LOOK / 2)
        val begin = System.nanoTime()
        // `SafetyReader.close` does this on the main thread.
        model.close()
        val waited = (System.nanoTime() - begin) / 1_000_000
        worker.join()
        assertTrue("the main thread stood still for $waited ms", waited < Interpreter.ONE_LOOK * 2)
    }

    @Test
    fun `nothing opens the model again after closing`() {
        val model = PeopleModel(context)
        val image = Bitmap.createBitmap(1600, 1200, Bitmap.Config.ARGB_8888)
        val part = Rect(0, 0, 960, 960)
        model.look(image, part)
        model.close()
        // The next part of the image that was being looked at.
        runCatching { model.look(image, part) }
        assertEquals("models that nobody closes", 0, Interpreter.open.get())
    }

    @Test
    fun `an app that opens right after a search was ended by force waits for its last change`() {
        val closed = ClosedSearch(context) {}
        Handler.goTo(1_000)
        closed.destroy()
        Handler.goTo(1_100)
        var isTurnTaken = false
        val app = LaterSearch(context, DartExecutor().binaryMessenger)
        CoroutineScope(Dispatchers.Main).launch {
            app.takeTurn()
            isTurnTaken = true
        }
        val isEarly = isTurnTaken
        Handler.goTo(5_000)
        assertTrue(isTurnTaken)
        assertTrue("the app opens the database although a change may still begin", !isEarly)
    }

    @Test
    fun `a search on the charger waits for the last change of the one before it`() {
        val first = service()
        first.onStartJob(parameters())
        Handler.goTo(1_000)
        // Unplugged, and plugged in again before the search has let go.
        first.onStopJob(parameters())
        Handler.goTo(2_000)
        service().onStartJob(parameters())
        Handler.goTo(20_000)
        val (old, new) = FlutterEngine.all
        val between = new.startedAt - old.destroyedAt!!
        assertTrue("the next search began after $between ms", between >= 1_000)
    }

    /** Lets the main thread work until [call] has its answer. The clock stands still. */
    private fun <T> answerTo(call: ((Result<T>) -> Unit) -> Unit): Result<T> {
        var answer: Result<T>? = null
        call { answer = it }
        while (answer == null) {
            Handler.goTo(Handler.now)
            Thread.sleep(5)
        }
        return answer!!
    }

    private fun SafetyReader.lookCloser(callback: (Result<PeopleRow?>) -> Unit) =
        findPeople("content://media/7", 1600, 0.1, 0.5, 0.6, callback)

    @Test
    fun `an image for which the reader never answers does not hold up the next one`() {
        TextRecognizer.firstIsStuck = true
        val reader = TextReader(context)
        val stuck = answerTo { reader.readText("content://media/7", 800_000, 0, 0.0, 1.0, it) }
        assertTrue("$stuck", stuck.exceptionOrNull() is TimeoutException)
        val next = answerTo { reader.readText("content://media/6", 800_000, 0, 0.0, 1.0, it) }
        assertEquals(emptyList<TextLine>(), next.getOrThrow())
        assertEquals(listOf(true, false), TextRecognizer.all.map { it.isClosed })
        reader.close()
    }

    @Test
    fun `the models are given back a minute after the last image, and opened again`() {
        val safety = SafetyReader(context)
        val text = TextReader(context)
        answerTo { safety.lookCloser(it) }.getOrThrow()
        answerTo { text.readText("content://media/7", 800_000, 0, 0.0, 1.0, it) }.getOrThrow()
        Handler.goTo(Handler.now + 50_000)
        assertEquals(1, Interpreter.open.get())
        answerTo { safety.lookCloser(it) }.getOrThrow()
        // A minute after the first image, but not after the second.
        Handler.goTo(Handler.now + 50_000)
        assertEquals(1, Interpreter.open.get())
        assertEquals(1, FaceDetector.open.get())
        Handler.goTo(Handler.now + 10_000)
        assertEquals(0, Interpreter.open.get())
        assertEquals(0, FaceDetector.open.get())
        assertTrue(TextRecognizer.all.all { it.isClosed })
        assertEquals(0.0, answerTo { safety.lookCloser(it) }.getOrThrow()!!.person, 0.0)
        safety.close()
        text.close()
    }

    @Test
    fun `closing the reader never holds up the main thread, and leaves nothing open`() {
        val safety = SafetyReader(context)
        safety.lookCloser {}
        repeat(5000) { if (Interpreter.open.get() == 0) Thread.sleep(1) }
        assertEquals(1, Interpreter.open.get())
        val begin = System.nanoTime()
        safety.close()
        val waited = (System.nanoTime() - begin) / 1_000_000
        assertTrue("the main thread stood still for $waited ms", waited < Interpreter.ONE_LOOK / 2)
        Thread.sleep(Interpreter.ONE_LOOK * 5)
        assertEquals(0, Interpreter.open.get())
        assertEquals(0, FaceDetector.open.get())
    }

    @Test
    fun `a notice after a festival comes between 9 in the morning and 10 at night`() {
        fun waitsUntil(time: String) =
            Reminders.morningAfter(LocalDateTime.parse(time).atZone(ZoneId.of("Asia/Kolkata")))
                ?.toLocalDateTime()
                ?.toString()
        assertEquals("2027-01-02T09:00", waitsUntil("2027-01-02T02:14"))
        assertEquals("2027-01-02T09:00", waitsUntil("2027-01-02T08:59"))
        assertEquals(null, waitsUntil("2027-01-02T09:00"))
        assertEquals(null, waitsUntil("2027-01-02T21:59"))
        // Over the end of a year too.
        assertEquals("2028-01-01T09:00", waitsUntil("2027-12-31T22:00"))
    }

    private fun service() =
        FinishSearchService().also {
            ContextWrapper::class.java
                .getDeclaredMethod("attachBaseContext", Context::class.java)
                .apply { isAccessible = true }
                .invoke(it, context)
        }

    /** Without its constructor, which is not for apps. */
    private fun parameters(): JobParameters {
        val unsafe =
            Unsafe::class.java
                .getDeclaredField("theUnsafe")
                .apply { isAccessible = true }
                .get(null) as Unsafe
        return unsafe.allocateInstance(JobParameters::class.java) as JobParameters
    }
}
