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
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.CompletableDeferred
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
        newBinding.addRequestPermissionsResultListener(this)
    }

    /** With [nobodyWillAnswer], the screen is gone for good and nobody will answer the question. */
    fun detach(nobodyWillAnswer: Boolean) {
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
        if (nobodyWillAnswer) finishQuestion()
    }

    override fun checksWhileClosed() = true

    override suspend fun noticesAllowed(): Boolean {
        val channel = notices.getNotificationChannel(CHANNEL)
        return notices.areNotificationsEnabled() &&
            channel?.importance != NotificationManager.IMPORTANCE_NONE
    }

    override suspend fun askToAllowNotices(): Boolean {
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
        return noticesAllowed()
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

    override fun showNotice(
        channelName: String,
        title: String,
        body: String,
    ) {
        // Low means no sound and no pop-up: the check often runs at night.
        notices.createNotificationChannel(
            NotificationChannel(CHANNEL, channelName, NotificationManager.IMPORTANCE_LOW),
        )
        val open =
            context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
                PendingIntent.getActivity(context, 0, it, PendingIntent.FLAG_IMMUTABLE)
            }
        notices.notify(
            NOTICE,
            Notification
                .Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.engine_notice)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build(),
        )
    }

    override suspend fun planNotices(notices: List<PlannedNotice>): Unit =
        throw UnsupportedOperationException("Android checks every day instead.")

    private companion object {
        const val CHANNEL = "festival_reminders"
        const val NOTICE = 0x5348
        const val JOB = 0x5348
        const val REQUEST_CODE = 0x5349
    }
}
