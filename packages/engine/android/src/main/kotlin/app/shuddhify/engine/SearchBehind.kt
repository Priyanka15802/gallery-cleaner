package app.shuddhify.engine

import android.app.ActivityManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import java.util.concurrent.TimeUnit

/**
 * Keeps the person's search alive behind other apps, with [SearchBehindService]. When the app
 * is closed meanwhile, it goes on with the search itself. Used on the main thread only.
 */
internal object SearchBehind {
    class Words(
        val channelName: String,
        val title: String,
        val stop: String,
    )

    private enum class Alone { NO, SOON, YES }

    private const val TAG = "SearchBehind"

    // Lets the closed app let go of its database.
    private val UNTIL_ALONE = TimeUnit.SECONDS.toMillis(5)

    private val clock = Handler(Looper.getMainLooper())
    private var alone = Alone.NO
    private var isStoppedForGood = false

    var words: Words? = null
        private set
    var done = 0L
        private set
    var total = 0L
        private set

    /** Null while nothing goes on behind. */
    var service: SearchBehindService? = null

    /** The app was closed, and the search is ours until the app is opened again. */
    val isAlone get() = alone != Alone.NO

    val isSearching get() = LaterSearch.isAppSearching || isAlone

    /** Whether this build has the service, and the person lets the app work behind others. */
    fun isPossible(context: Context): Boolean {
        val service = ComponentName(context, SearchBehindService::class.java)
        try {
            context.packageManager.getServiceInfo(service, 0)
        } catch (_: PackageManager.NameNotFoundException) {
            return false
        }
        return !context.getSystemService(ActivityManager::class.java).isBackgroundRestricted
    }

    fun name(newWords: Words) {
        words = newWords
        service?.show()
    }

    fun searchBegins(context: Context) {
        done = 0
        total = 0
        start(context)
    }

    /** Only in front of the person. Android would not allow it at any other time either. */
    private fun start(context: Context) {
        if (words == null || !Reminders.isAppOnScreen || !isPossible(context)) return
        try {
            // Not startForegroundService: a search can end before the service is there.
            context.startService(Intent(context, SearchBehindService::class.java))
        } catch (error: IllegalStateException) {
            // The app went away at this moment. The charger is still there for the rest.
            Log.w(TAG, "The search does not go on behind other apps.", error)
        }
    }

    fun searchIsAt(
        context: Context,
        newDone: Long,
        newTotal: Long,
        isResting: Boolean,
    ) {
        // A search on the charger says so too, and has no notification.
        if (!isSearching) return
        done = newDone
        total = newTotal
        // Not started yet when the app had no window at first, or after Android's six hours.
        service?.searchIsAlive(isResting) ?: start(context)
    }

    /** The app's search has ended, for whatever reason. */
    fun searchEnds() {
        service?.leave()
    }

    /** The app has been closed in the middle of its search. */
    fun appCloses(context: Context) {
        if (service == null || isAlone || LaterSearch.isAppOpen) return
        alone = Alone.SOON
        isStoppedForGood = false
        clock.postDelayed({
            // Left from a job that has ended.
            val wait = ClosedSearch.makeWay()
            if (wait > 0) clock.postDelayed({ goOnAlone(context) }, wait) else goOnAlone(context)
        }, UNTIL_ALONE)
    }

    private fun goOnAlone(context: Context) {
        alone = Alone.YES
        ClosedSearch(context) { aloneEnded(context, it) }
    }

    /** The app takes over. A search without it is ended by [LaterSearch.takeTurn]. */
    fun appOpens() {
        if (alone != Alone.SOON) return
        stopWaiting()
        service?.leave()
    }

    private fun stopWaiting() {
        clock.removeCallbacksAndMessages(null)
        alone = Alone.NO
    }

    private fun aloneEnded(
        context: Context,
        state: SearchState,
    ) {
        alone = Alone.NO
        if (state == SearchState.OVER || isStoppedForGood) {
            LaterSearch.cancelPlan(context)
        } else {
            LaterSearch.plan(context)
        }
        service?.leave()
    }

    /** The person taps Stop in the notification. */
    fun stopTapped(context: Context) {
        LaterSearch.cancelPlan(context)
        when (alone) {
            Alone.NO -> {
                LaterSearch.stopTapped()
            }

            Alone.SOON -> {
                stopWaiting()
            }

            Alone.YES -> {
                // The service stays until the search has noted this and ended. A phone may end
                // the app as soon as it is gone, and the search would begin again.
                if (!isStoppedForGood) ClosedSearch.current?.stopForGood()
                isStoppedForGood = true
                return
            }
        }
        service?.leave()
    }

    /** Android's six hours are over. The rest waits for the charger, or for the app. */
    fun timeIsUp(context: Context) {
        LaterSearch.plan(context)
        when (alone) {
            Alone.NO -> Unit
            Alone.SOON -> stopWaiting()
            Alone.YES -> ClosedSearch.current?.stop()
        }
        service?.leave()
    }
}

internal class SearchBehindBridge(
    private val context: Context,
) : BehindPhoneApi {
    override fun goesOnBehind() = SearchBehind.isPossible(context)

    override fun nameSearchBehind(
        channelName: String,
        title: String,
        stop: String,
    ) = SearchBehind.name(SearchBehind.Words(channelName, title, stop))

    override fun searchIsAt(
        done: Long,
        total: Long,
        isResting: Boolean,
    ) = SearchBehind.searchIsAt(context, done, total, isResting)
}
