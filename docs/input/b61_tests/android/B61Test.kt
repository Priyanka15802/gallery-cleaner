package app.shuddhify.engine

import android.app.job.JobParameters
import android.content.Context
import android.content.ContextWrapper
import android.content.res.AssetManager
import android.graphics.Bitmap
import android.graphics.Rect
import android.os.Handler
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
import java.util.concurrent.CountDownLatch
import kotlin.concurrent.thread

/** B61, see `run.sh`. The engine's own Kotlin on a pretend phone. */
@OptIn(ExperimentalCoroutinesApi::class)
class B61Test {
    private val context: Context =
        object : ContextWrapper(null) {
            override fun getApplicationContext(): Context = this

            override fun getAssets(): AssetManager = AssetManager()
        }

    @Before
    fun startAnew() {
        Dispatchers.setMain(UnconfinedTestDispatcher())
        Handler.startAnew()
        FlutterEngine.all.clear()
        Interpreter.open.set(0)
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
