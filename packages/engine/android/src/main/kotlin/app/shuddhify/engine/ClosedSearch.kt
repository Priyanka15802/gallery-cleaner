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
import kotlinx.coroutines.withTimeoutOrNull

/** Runs `finishSearch` in `closed_search.dart` without a screen. Used on the main thread only. */
internal class ClosedSearch(
    context: Context,
    private val onEnded: (SearchState) -> Unit,
) : ClosedSearchApi {
    private val main = Handler(Looper.getMainLooper())
    private val engine: FlutterEngine

    private var isEnded = false

    /** From then on it writes nothing. */
    val whenOver = CompletableDeferred<Unit>()

    init {
        current = this
        latest = this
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
        if (isEnded) return
        CoroutineScope(Dispatchers.Main).launch {
            // When it cannot answer, the clock below ends it. Destroyed before that, it never
            // will.
            runCatching { withTimeoutOrNull(LONGEST_WAIT) { tell() } }
        }
        main.postDelayed(::destroy, LONGEST_WAIT)
    }

    /** By force. Better [stop], because the search may be writing at this moment. */
    fun destroy() = finish(SearchState.UNFINISHED) { main.postDelayed(it, LAST_CHANGE) }

    private fun finish(
        state: SearchState,
        whenSaved: (Runnable) -> Unit = Runnable::run,
    ) {
        if (isEnded) return
        isEnded = true
        main.removeCallbacksAndMessages(null)
        if (current === this) current = null
        engine.destroy()
        // The app may open the database now.
        whenSaved {
            if (latest === this) latest = null
            whenOver.complete(Unit)
        }
        onEnded(state)
    }

    companion object {
        private const val LIBRARY = "package:engine/src/scan/closed_search.dart"

        // The app waits for this when it opens. The search lets go by itself after two
        // seconds (`_untilLetGo` in `real_engine.dart`).
        private const val LONGEST_WAIT = 10_000L

        // A change that has just been handed to the database still begins after its engine is
        // gone. An app that opens the database before that does not notice, and then waits
        // for the end of that change for good.
        private const val LAST_CHANGE = 1000L

        var current: ClosedSearch? = null
            private set

        /** The same, but until it writes nothing any more. */
        var latest: ClosedSearch? = null
            private set

        /**
         * Ends the one that is left, by force. The next one may begin after so many
         * milliseconds.
         */
        fun makeWay(): Long {
            current?.destroy()
            return if (latest == null) 0 else LAST_CHANGE
        }
    }
}
