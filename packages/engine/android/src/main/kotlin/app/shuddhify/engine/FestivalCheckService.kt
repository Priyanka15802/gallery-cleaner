package app.shuddhify.engine

import android.app.job.JobParameters
import android.app.job.JobService
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor.DartEntrypoint

/** Runs `festivalCheck` in `real_reminders.dart` without a screen, and stops when it is over. */
class FestivalCheckService : JobService() {
    private var engine: FlutterEngine? = null

    override fun onStartJob(params: JobParameters): Boolean {
        if (Reminders.waitForMorning(this)) return false
        val flutter = FlutterInjector.instance().flutterLoader()
        flutter.startInitialization(applicationContext)
        flutter.ensureInitializationComplete(applicationContext, null)
        // This also starts the app's plugins, so the check has the same bridge as the app.
        val started = FlutterEngine(applicationContext)
        engine = started
        FestivalCheckApi.setUp(
            started.dartExecutor.binaryMessenger,
            object : FestivalCheckApi {
                // Later, because the answer to this call still has to go back.
                override fun finished() {
                    Handler(Looper.getMainLooper()).post {
                        if (stop()) jobFinished(params, false)
                    }
                }
            },
        )
        started.dartExecutor.executeDartEntrypoint(
            DartEntrypoint(flutter.findAppBundlePath(), LIBRARY, "festivalCheck"),
        )
        return true
    }

    /** The phone needs its strength elsewhere, or was unplugged. It tries again later. */
    override fun onStopJob(params: JobParameters): Boolean {
        stop()
        return true
    }

    private fun stop(): Boolean {
        val running = engine ?: return false
        engine = null
        running.destroy()
        return true
    }

    private companion object {
        const val LIBRARY = "package:engine/src/reminders/real_reminders.dart"
    }
}
