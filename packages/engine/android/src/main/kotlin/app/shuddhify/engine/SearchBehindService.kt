package app.shuddhify.engine

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import android.util.Log
import java.text.NumberFormat
import java.util.concurrent.TimeUnit

/**
 * The quiet notification of a search that goes on behind other apps, and what keeps the phone
 * from putting it to sleep. [SearchBehind] decides when it comes and goes. Only a build with
 * `src/behind/AndroidManifest.xml` has it.
 */
class SearchBehindService : Service() {
    private val notices by lazy { getSystemService(NotificationManager::class.java) }
    private val alarms by lazy { getSystemService(AlarmManager::class.java) }
    private val awake by lazy {
        getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "engine:search")
            .apply { setReferenceCounted(false) }
    }

    private var isInFront = false
    private var isResting = false
    private var isSwipedAway = false
    private var lastShown = 0L

    private val charger =
        object : BroadcastReceiver() {
            override fun onReceive(
                context: Context,
                intent: Intent,
            ) = lookAgain()
        }

    override fun onBind(intent: Intent): IBinder? = null

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int,
    ): Int {
        when (intent?.action) {
            STOP -> SearchBehind.stopTapped(applicationContext)
            LOOK_AGAIN -> if (isResting) lookAgain()
            SWIPED_AWAY -> isSwipedAway = true
            else -> comeToFront()
        }
        // Also when a button was tapped at the very end and Android made a new service for it.
        if (!isInFront) stopSelf()
        // Android must not start it anew by itself. The job on the charger has the rest.
        return START_NOT_STICKY
    }

    private fun comeToFront() {
        if (isInFront || !SearchBehind.isSearching) return
        val notification = notification() ?: return
        try {
            startForeground(ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } catch (error: IllegalStateException) {
            // From Android 12 on: the app is no longer in front.
            Log.w("SearchBehind", "Android does not let the search go on.", error)
            return
        }
        isInFront = true
        SearchBehind.service = this
        awake.acquire(LONGEST_SILENCE)
    }

    /** Heard about every second while images are read, less often in between. */
    internal fun searchIsAlive(rests: Boolean) {
        if (rests != isResting) {
            isResting = rests
            if (rests) rest() else endRest()
        }
        if (!rests) awake.acquire(LONGEST_SILENCE)
        val now = SystemClock.elapsedRealtime()
        if (now - lastShown >= BETWEEN_NEWS) show()
    }

    internal fun show() {
        // Whoever swipes it away does not want it back with the next image.
        if (isSwipedAway || !isInFront) return
        lastShown = SystemClock.elapsedRealtime()
        notification()?.let { notices.notify(ID, it) }
    }

    /** The phone may sleep. It wakes for a moment now and then to ask whether it is time. */
    private fun rest() {
        awake.release()
        registerReceiver(charger, IntentFilter(Intent.ACTION_POWER_CONNECTED))
        planToLookAgain()
    }

    private fun endRest() {
        unregisterReceiver(charger)
        alarms.cancel(ask(LOOK_AGAIN))
    }

    private fun lookAgain() {
        // The search asks the phone every three seconds. Awake, it goes on by itself.
        awake.acquire(TIME_TO_ASK)
        planToLookAgain()
    }

    private fun planToLookAgain() =
        alarms.setAndAllowWhileIdle(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + BETWEEN_LOOKS,
            ask(LOOK_AGAIN),
        )

    internal fun leave() {
        letGo()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun letGo() {
        if (!isInFront) return
        isInFront = false
        if (SearchBehind.service === this) SearchBehind.service = null
        if (isResting) endRest()
        isResting = false
        awake.release()
    }

    // From Android 15 on. Whoever does not leave within seconds is closed by force.
    override fun onTimeout(
        startId: Int,
        fgsType: Int,
    ) {
        SearchBehind.timeIsUp(applicationContext)
        leave()
    }

    override fun onDestroy() {
        letGo()
        super.onDestroy()
    }

    private fun ask(what: String): PendingIntent =
        PendingIntent.getService(
            this,
            0,
            Intent(this, SearchBehindService::class.java).setAction(what),
            PendingIntent.FLAG_IMMUTABLE,
        )

    private fun notification(): Notification? {
        val words = SearchBehind.words ?: return null
        val done = SearchBehind.done
        val total = SearchBehind.total
        // Low means no sound and no pop-up.
        notices.createNotificationChannel(
            NotificationChannel(CHANNEL, words.channelName, NotificationManager.IMPORTANCE_LOW)
                .apply { setShowBadge(false) },
        )
        val builder =
            Notification
                .Builder(this, CHANNEL)
                .setSmallIcon(R.drawable.engine_notice)
                .setContentTitle(words.title)
                .setCategory(Notification.CATEGORY_PROGRESS)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setProgress(total.toInt(), done.toInt(), total == 0L)
                .setContentIntent(Reminders.openApp(this))
                .setDeleteIntent(ask(SWIPED_AWAY))
                .addAction(Notification.Action.Builder(null, words.stop, ask(STOP)).build())
        if (total > 0) {
            val number = NumberFormat.getIntegerInstance()
            builder.setContentText("${number.format(done)} / ${number.format(total)}")
        }
        return builder.build()
    }

    private companion object {
        const val CHANNEL = "search_behind"
        const val ID = 0x534C
        const val STOP = "stop"
        const val LOOK_AGAIN = "look again"
        const val SWIPED_AWAY = "swiped away"

        // Android drops news that comes faster than a few times a second.
        const val BETWEEN_NEWS = 1000L

        // Comparing the files of a large gallery can take minutes without a word. A search that
        // hangs must not keep the phone awake for good.
        val LONGEST_SILENCE = TimeUnit.MINUTES.toMillis(10)
        val BETWEEN_LOOKS = TimeUnit.MINUTES.toMillis(10)
        val TIME_TO_ASK = TimeUnit.SECONDS.toMillis(10)
    }
}
