package app.shuddhify.engine

import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeoutOrNull
import java.util.concurrent.TimeUnit

/** Plans the rest of the app's search for when the phone charges. Used on the main thread only. */
internal class LaterSearch(
    private val context: Context,
    private val messenger: BinaryMessenger,
) : LaterSearchApi {
    override suspend fun takeTurn() {
        // First, so that no search starts while we wait for the other one to end.
        apps.add(this)
        SearchBehind.appOpens()
        ClosedSearch.current?.stop()
        // Also one that was ended by force a moment ago.
        ClosedSearch.latest?.whenOver?.await()
    }

    override fun searchIs(state: SearchState) {
        when (state) {
            SearchState.RUNNING -> {
                searching = this
                // Planned anew, because an old plan may wait for hours after a failed try.
                if (FinishSearchService.current == null) plan(context)
                SearchBehind.searchBegins(context)
            }

            SearchState.UNFINISHED -> {
                searching = null
                SearchBehind.searchEnds()
                FinishSearchService.current?.end(FinishSearchService.Next.LATER)
            }

            SearchState.OVER -> {
                searching = null
                cancelPlan(context)
                SearchBehind.searchEnds()
                FinishSearchService.current?.end(FinishSearchService.Next.NEVER)
                ClosedSearch.current?.stop()
            }
        }
    }

    /** The app has been closed. */
    fun close() {
        apps.remove(this)
        if (searching !== this) return
        searching = null
        SearchBehind.appCloses(context)
        FinishSearchService.current?.end(FinishSearchService.Next.SOON)
    }

    companion object {
        const val JOB = 0x534B

        // An app that is gone never answers.
        private const val LONGEST_ANSWER = 10_000L

        /** Those that may write to the database, until their app is closed. */
        private val apps = mutableSetOf<LaterSearch>()
        private var searching: LaterSearch? = null

        val isAppOpen get() = apps.isNotEmpty()
        val isAppSearching get() = searching != null

        /** Ends the app's search, as Stop in the app does. */
        fun stopTapped() {
            val app = searching ?: return
            CoroutineScope(Dispatchers.Main).launch {
                // The app may be closing. Then nobody searches any more.
                runCatching {
                    withTimeoutOrNull(LONGEST_ANSWER) { StopButtonApi(app.messenger).stopTapped() }
                }
            }
        }

        fun cancelPlan(context: Context) =
            context.getSystemService(JobScheduler::class.java).cancel(JOB)

        /** Takes the place of an earlier plan. */
        fun plan(context: Context) {
            val job =
                JobInfo
                    .Builder(JOB, ComponentName(context, FinishSearchService::class.java))
                    .setRequiresCharging(true)
                    .setPersisted(true)
                    // Lets a job that ends now be gone before the next one starts.
                    .setMinimumLatency(TimeUnit.SECONDS.toMillis(5))
                    .setBackoffCriteria(
                        TimeUnit.MINUTES.toMillis(10),
                        JobInfo.BACKOFF_POLICY_LINEAR,
                    ).build()
            context.getSystemService(JobScheduler::class.java).schedule(job)
        }
    }
}
