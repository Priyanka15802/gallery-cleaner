package app.shuddhify.engine

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin

/** The Android side of the bridge. It answers questions and decides nothing. */
class EnginePlugin :
    FlutterPlugin,
    PhoneApi {
    private lateinit var context: Context
    private lateinit var textReader: TextReader

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        PhoneApi.setUp(binding.binaryMessenger, this)
        textReader = TextReader(context)
        TextApi.setUp(binding.binaryMessenger, textReader)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        PhoneApi.setUp(binding.binaryMessenger, null)
        TextApi.setUp(binding.binaryMessenger, null)
        textReader.close()
    }

    override fun deviceInfo() =
        DeviceInfo(
            model = "${Build.MANUFACTURER} ${Build.MODEL}",
            systemVersion = "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})",
        )

    override fun openSystemSettings() {
        context.startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", context.packageName, null),
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }
}
