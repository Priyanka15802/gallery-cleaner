package gallery.cleaner.app

import android.app.LocaleManager
import android.os.Build
import android.os.LocaleList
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
