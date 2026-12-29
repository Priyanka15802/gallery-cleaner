package app.shuddhify.engine_lab

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // A dark screen slows the phone down and would spoil a measurement.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        LatinReading.listen(flutterEngine.dartExecutor.binaryMessenger)
        LargeImage.listen(flutterEngine.dartExecutor.binaryMessenger, contentResolver)
    }
}
