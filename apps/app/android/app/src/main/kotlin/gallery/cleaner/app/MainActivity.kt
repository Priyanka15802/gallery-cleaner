package gallery.cleaner.app

import android.app.LocaleManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.LocaleList
import android.os.PowerManager
import android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The other side is lib/src/widgets/screen_on.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app/screen")
            .setMethodCallHandler { call, result ->
                if (call.method != "keepOn") return@setMethodCallHandler result.notImplemented()
                if (call.arguments == true) {
                    window.addFlags(FLAG_KEEP_SCREEN_ON)
                } else {
                    window.clearFlags(FLAG_KEEP_SCREEN_ON)
                }
                result.success(null)
            }
        // The other side is lib/src/state/phone_tired.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app/tired")
            .setMethodCallHandler { call, result ->
                if (call.method != "read") return@setMethodCallHandler result.notImplemented()
                val power = getSystemService(PowerManager::class.java)
                val battery = getSystemService(BatteryManager::class.java)
                val percent = battery.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
                // The search rests below 15 per cent without a charger (pace.dart).
                val low = power.isPowerSaveMode || (percent in 0..14 && !battery.isCharging)
                val warm = power.currentThermalStatus >= PowerManager.THERMAL_STATUS_MODERATE
                result.success(low || warm)
            }
        // The other side is lib/src/state/mail_app.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app/mail")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "model" -> result.success("${Build.MANUFACTURER} ${Build.MODEL}")
                    "open" -> {
                        val mail =
                            Intent(Intent.ACTION_SENDTO, Uri.parse(call.arguments as String))
                        try {
                            startActivity(mail)
                            result.success(true)
                        } catch (noMailApp: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        // The other side is lib/src/state/rating_question.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app/shop")
            .setMethodCallHandler { call, result ->
                if (call.method != "page") return@setMethodCallHandler result.notImplemented()
                val page =
                    Uri.parse("https://play.google.com/store/apps/details?id=$packageName")
                val inStore = Intent(Intent.ACTION_VIEW, page).setPackage("com.android.vending")
                // A phone without Google Play shows the page in its browser.
                val opened =
                    listOf(inStore, Intent(Intent.ACTION_VIEW, page)).any {
                        try {
                            startActivity(it)
                            true
                        } catch (nothingOpensIt: ActivityNotFoundException) {
                            false
                        }
                    }
                result.success(opened)
            }
        // The other side is lib/src/state/phone_language.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app/language")
            .setMethodCallHandler { call, result ->
                // Older phones have no language for one app.
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                    return@setMethodCallHandler result.success(null)
                }
                val phone = getSystemService(LocaleManager::class.java)
                when (call.method) {
                    "read" -> result.success(phone.applicationLocales.get(0)?.language ?: "")
                    "write" -> {
                        // An empty text gives an empty list: the phone's own language.
                        phone.applicationLocales =
                            LocaleList.forLanguageTags(call.arguments as String)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
