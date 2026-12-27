package app.shuddhify.engine

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor.DartEntrypoint
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/** Runs `finishSearch` in `closed_search.dart` without a screen. Used on the main thread only. */
internal class ClosedSearch(
    context: Context,
    private val onEnded: (SearchState) -> Unit,
) : ClosedSearchApi {
    private val main = Handler(Looper.getMainLooper())
    private val engine: FlutterEngine

    /** From then on it writes nothing. */
    val whenOver = CompletableDeferred<Unit>()

    init {
        current = this
        val flutter = FlutterInjector.instance().flutterLoader()
        flutter.startInitialization(context)
        flutter.ensureInitializationComplete(context, null)
        // This also starts the app's plugins, so the search has the same bridge as the app.
        engine = FlutterEngine(context)
        ClosedSearchApi.setUp(engine.dartExecutor.binaryMessenger, this)
        engine.dartExecutor.executeDartEntrypoint(
            DartEntrypoint(flutter.findAppBundlePath(), LIBRARY, "finishSearch"),
        )
    }

    // Later, because the answer to this call still has to go back.
    override fun ended(state: SearchState) {
        main.post { finish(state) }
    }

    /** Lets it save the images that are open. It ends soon after. */
    fun stop() = stop { ClosedSearchStopApi(engine.dartExecutor.binaryMessenger).stop() }

    /** The same, when it is the person who stops it. */
    fun stopForGood() =
        stop { StopButtonApi(engine.dartExecutor.binaryMessenger).stopTapped() }

    private fun stop(tell: suspend () -> Unit) {
        if (whenOver.isCompleted) return
        CoroutineScope(Dispatchers.Main).launch {
            // When it cannot answer, the clock below ends it.
            runCatching { tell() }
        }
        main.postDelayed(::destroy, LONGEST_WAIT)
    }

    fun destroy() = finish(SearchState.UNFINISHED)

    private fun finish(state: SearchState) {
        if (whenOver.isCompleted) return
        main.removeCallbacksAndMessages(null)
        if (current === this) current = null
        engine.destroy()
        whenOver.complete(Unit)
        onEnded(state)
    }

    companion object {
        private const val LIBRARY = "package:engine/src/scan/closed_search.dart"

        // The app waits for this when it opens.
        private const val LONGEST_WAIT = 5000L

        var current: ClosedSearch? = null
            private set
    }
}
