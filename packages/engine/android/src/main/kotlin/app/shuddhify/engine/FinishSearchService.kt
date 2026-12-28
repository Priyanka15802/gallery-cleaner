package app.shuddhify.engine

import android.app.job.JobParameters
import android.app.job.JobService
import android.os.Handler
import android.os.Looper
import java.util.concurrent.TimeUnit

/**
 * Android starts this while the phone charges and a search is unfinished. When the app is
 * still there and searching, this only keeps Android from putting it to sleep. Otherwise it
 * goes on with the search itself.
 */
class FinishSearchService : JobService() {
    internal enum class Next { NEVER, SOON, LATER }

    private val clock = Handler(Looper.getMainLooper())
    private var running: JobParameters? = null
    private var isTimeUp = false

    override fun onStartJob(params: JobParameters): Boolean {
        if (SearchBehind.isAlone) {
            // The search goes on behind other apps already.
            jobFinished(params, true)
            return true
        }
        // Left from a job that Android has stopped.
        val wait = ClosedSearch.makeWay()
        running = params
        current = this
        isTimeUp = false
        clock.postDelayed(::timeIsUp, SLICE)
        // The end of this job also ends the wait.
        if (wait > 0) clock.postDelayed(::begin, wait) else begin()
        return true
    }

    private fun begin() {
        if (!LaterSearch.isAppOpen) {
            ClosedSearch(applicationContext, ::searchEnded)
        } else if (!LaterSearch.isAppSearching) {
            // The search has failed, and the app may still write something else.
            end(Next.LATER)
        }
    }

    /** Ends a little before Android would, which counts that as a fault. */
    private fun timeIsUp() {
        isTimeUp = true
        ClosedSearch.current?.stop() ?: end(Next.SOON)
    }

    private fun searchEnded(state: SearchState) =
        end(
            when {
                state == SearchState.OVER -> Next.NEVER
                isTimeUp -> Next.SOON
                else -> Next.LATER
            },
        )

    internal fun end(next: Next) {
        val params = forget() ?: return
        jobFinished(params, next == Next.LATER)
        if (next == Next.SOON) LaterSearch.plan(applicationContext)
    }

    /** The phone needs its strength elsewhere, or was unplugged. It tries again later. */
    override fun onStopJob(params: JobParameters): Boolean {
        val wasRunning = forget() != null
        if (wasRunning) ClosedSearch.current?.stop()
        return wasRunning
    }

    private fun forget(): JobParameters? {
        clock.removeCallbacksAndMessages(null)
        if (current === this) current = null
        return running.also { running = null }
    }

    internal companion object {
        // Android gives a job ten minutes.
        val SLICE = TimeUnit.MINUTES.toMillis(8)

        /** The job that runs now. */
        var current: FinishSearchService? = null
            private set
    }
}
