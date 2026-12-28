package app.shuddhify.engine

import android.os.Handler
import com.google.android.gms.tasks.Task
import com.google.android.gms.tasks.Tasks
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException

/**
 * What a model says, or a [TimeoutException]. The model may still be at work then, so whoever asked
 * must not touch its picture any more, and needs another model for the next one.
 *
 * Seconds are counted one by one: Android freezes an app that is behind others, and one long wait
 * would be over at the moment the person comes back.
 */
internal fun <T> Task<T>.answer(): T {
    repeat(LONGEST_ANSWER) {
        try {
            return Tasks.await(this, 1, TimeUnit.SECONDS)
        } catch (_: TimeoutException) {
            // Once more.
        }
    }
    throw TimeoutException("The model did not answer.")
}

// `patience.dart` waits longer than this.
private const val LONGEST_ANSWER = 20

/**
 * Calls [letGo] when nobody has used the models for a minute. They take a lot of memory, and a phone
 * with little of it would close the app sooner. Used on the main thread only.
 */
internal class WhenIdle(
    private val main: Handler,
    private val letGo: () -> Unit,
) {
    private var atWork = 0
    private val timeIsUp = Runnable { letGo() }

    fun begins() {
        atWork++
        main.removeCallbacks(timeIsUp)
    }

    fun ends() {
        atWork--
        if (atWork == 0) main.postDelayed(timeIsUp, UNTIL_IDLE)
    }

    private companion object {
        val UNTIL_IDLE = TimeUnit.MINUTES.toMillis(1)
    }
}
