package app.shuddhify.engine

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.view.View
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.CompletableDeferred
import java.time.Duration
import java.time.ZonedDateTime
import java.util.concurrent.TimeUnit

/** Shows notices and starts the daily check. Dart decides whether there is anything to say. */
internal class Reminders(
    private val context: Context,
) : ReminderPhoneApi,
    PluginRegistry.RequestPermissionsResultListener {
    private val notices = context.getSystemService(NotificationManager::class.java)
    private val jobs = context.getSystemService(JobScheduler::class.java)
    private var binding: ActivityPluginBinding? = null

    // Two calls at once share one question.
    private var question: CompletableDeferred<Unit>? = null

    fun attach(newBinding: ActivityPluginBinding) {
        binding = newBinding
        withScreen.add(this)
        newBinding.addRequestPermissionsResultListener(this)
    }

    /** With [nobodyWillAnswer], the screen is gone for good and nobody will answer the question. */
    fun detach(nobodyWillAnswer: Boolean) {
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
        withScreen.remove(this)
        if (nobodyWillAnswer) finishQuestion()
    }

    override fun checksWhileClosed() = true

    override fun isAppOnScreen() = isAppOnScreen

    override suspend fun noticesAllowed(kind: NoticeKind): Boolean {
        val channel = notices.getNotificationChannel(channelOf(kind))
        return notices.areNotificationsEnabled() &&
            channel?.importance != NotificationManager.IMPORTANCE_NONE
    }

    override suspend fun askToAllowNotices(kind: NoticeKind): Boolean {
        val activity = binding?.activity
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            activity != null &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            val open =
                question ?: CompletableDeferred<Unit>().also {
                    question = it
                    activity.requestPermissions(
                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                        REQUEST_CODE,
                    )
                }
            open.await()
        }
        return noticesAllowed(kind)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_CODE) return false
        finishQuestion()
        return true
    }

    private fun finishQuestion() {
        question?.complete(Unit)
        question = null
    }

    override fun checkEveryDay(on: Boolean) {
        if (!on) {
            jobs.cancel(JOB)
            jobs.cancel(MORNING_JOB)
            return
        }
        // Scheduling it again would start the day anew.
        if (jobs.getPendingJob(JOB) != null) return
        val job =
            JobInfo
                .Builder(JOB, ComponentName(context, FestivalCheckService::class.java))
                .setPeriodic(TimeUnit.DAYS.toMillis(1))
                .setRequiresCharging(true)
                .setPersisted(true)
                .build()
        jobs.schedule(job)
    }

    override suspend fun showNotice(
        kind: NoticeKind,
        channelName: String,
        title: String,
        body: String,
    ) {
        // Low means no sound and no pop-up: phones mostly charge at night.
        notices.createNotificationChannel(
            NotificationChannel(channelOf(kind), channelName, NotificationManager.IMPORTANCE_LOW),
        )
        notices.notify(
            idOf(kind),
            Notification
                .Builder(context, channelOf(kind))
                .setSmallIcon(R.drawable.engine_notice)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setContentIntent(openApp(context))
                .setAutoCancel(true)
                .build(),
        )
    }

    override fun removeNotice(kind: NoticeKind) = notices.cancel(idOf(kind))

    private fun channelOf(kind: NoticeKind) =
        when (kind) {
            NoticeKind.FESTIVAL -> "festival_reminders"
            NoticeKind.SEARCH -> "search_finished"
        }

    private fun idOf(kind: NoticeKind) =
        when (kind) {
            NoticeKind.FESTIVAL -> 0x5348
            NoticeKind.SEARCH -> 0x534A
        }

    override suspend fun planNotices(notices: List<PlannedNotice>): Unit =
        throw UnsupportedOperationException("Android checks every day instead.")

    internal companion object {
        private const val JOB = 0x5348
        private const val MORNING_JOB = 0x534B

        // A notice says when it came, and "2:14 am" looks as if the app were up to something.
        private const val FIRST_HOUR = 9
        private const val LAST_HOUR = 21

        /**
         * Phones mostly charge at night. Then the check waits for the morning, and this is true.
         * It need not charge any more by then, because one look at the list costs little.
         */
        fun waitForMorning(
            context: Context,
            now: ZonedDateTime = ZonedDateTime.now(),
        ): Boolean {
            val morning = morningAfter(now) ?: return false
            val wait = Duration.between(now, morning).toMillis()
            val job =
                JobInfo
                    .Builder(MORNING_JOB, ComponentName(context, FestivalCheckService::class.java))
                    .setMinimumLatency(wait)
                    .setOverrideDeadline(wait + TimeUnit.HOURS.toMillis(2))
                    .setPersisted(true)
                    .build()
            context.getSystemService(JobScheduler::class.java).schedule(job)
            return true
        }

        /** Null at an hour at which a notice may come. */
        fun morningAfter(now: ZonedDateTime): ZonedDateTime? {
            if (now.hour in FIRST_HOUR..LAST_HOUR) return null
            val day = if (now.hour < FIRST_HOUR) now.toLocalDate() else now.toLocalDate().plusDays(1)
            return day.atTime(FIRST_HOUR, 0).atZone(now.zone)
        }

        private const val REQUEST_CODE = 0x5349

        /** Those that belong to a screen of the app. */
        private val withScreen = mutableSetOf<Reminders>()

        // The search without the app has a bridge of its own, so this asks for all of them. A
        // window is no longer visible behind another app, or when the phone is locked.
        val isAppOnScreen get() =
            withScreen.any {
                it.binding?.activity?.window?.decorView?.windowVisibility == View.VISIBLE
            }

        /** For a tap on a notice. */
        fun openApp(context: Context): PendingIntent? =
            context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
                PendingIntent.getActivity(context, 0, it, PendingIntent.FLAG_IMMUTABLE)
            }
    }
}
