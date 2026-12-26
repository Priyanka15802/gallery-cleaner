package app.shuddhify.engine

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.PowerManager

/** Says how warm the phone is and how full its battery. */
internal class Condition(
    private val context: Context,
) : ConditionApi {
    override fun condition(): ConditionFacts {
        // Android keeps the latest one, so this registers nothing.
        val battery =
            context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, -1) ?: -1
        return ConditionFacts(
            heat =
                context
                    .getSystemService(PowerManager::class.java)
                    .currentThermalStatus
                    .toLong(),
            batteryPercent = if (level < 0 || scale <= 0) null else level * 100L / scale,
            isPluggedIn = (battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) != 0,
        )
    }
}
