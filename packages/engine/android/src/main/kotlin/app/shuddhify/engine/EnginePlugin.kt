package app.shuddhify.engine

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** The Android side of the bridge. It answers questions and decides nothing. */
class EnginePlugin :
    FlutterPlugin,
    ActivityAware,
    PhoneApi {
    private lateinit var context: Context
    private lateinit var textReader: TextReader
    private lateinit var safetyReader: SafetyReader
    private lateinit var permission: PhotoPermission
    private lateinit var videoPermission: PhotoPermission
    private lateinit var gallery: Gallery
    private lateinit var reminders: Reminders
    private lateinit var bin: Bin
    private lateinit var laterSearch: LaterSearch

    // A few at a time, so that comparing files does not hold up the list.
    private val background = Dispatchers.IO.limitedParallelism(4)

    // With a way of their own, because four large files that are being compared would keep every
    // other one busy.
    private val previews = Dispatchers.IO.limitedParallelism(3)

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        permission = PhotoPermission(context)
        videoPermission = PhotoPermission(context, forVideos = true)
        gallery = Gallery(context.contentResolver)
        bin = Bin(context.contentResolver)
        PhoneApi.setUp(binding.binaryMessenger, this)
        textReader = TextReader(context)
        TextApi.setUp(binding.binaryMessenger, textReader)
        SecondReadingApi.setUp(binding.binaryMessenger, SecondReading(textReader))
        safetyReader = SafetyReader(context)
        SafetyApi.setUp(binding.binaryMessenger, safetyReader)
        reminders = Reminders(context)
        ReminderPhoneApi.setUp(binding.binaryMessenger, reminders)
        BinApi.setUp(binding.binaryMessenger, bin)
        laterSearch = LaterSearch(context, binding.binaryMessenger)
        LaterSearchApi.setUp(binding.binaryMessenger, laterSearch)
        BehindPhoneApi.setUp(binding.binaryMessenger, SearchBehindBridge(context))
        ConditionApi.setUp(binding.binaryMessenger, Condition(context))
        VideoPhoneApi.setUp(
            binding.binaryMessenger,
            Videos(context.contentResolver, videoPermission, background),
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        PhoneApi.setUp(binding.binaryMessenger, null)
        TextApi.setUp(binding.binaryMessenger, null)
        SecondReadingApi.setUp(binding.binaryMessenger, null)
        textReader.close()
        SafetyApi.setUp(binding.binaryMessenger, null)
        ReminderPhoneApi.setUp(binding.binaryMessenger, null)
        BinApi.setUp(binding.binaryMessenger, null)
        VideoPhoneApi.setUp(binding.binaryMessenger, null)
        LaterSearchApi.setUp(binding.binaryMessenger, null)
        BehindPhoneApi.setUp(binding.binaryMessenger, null)
        ConditionApi.setUp(binding.binaryMessenger, null)
        laterSearch.close()
        safetyReader.close()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        permission.attach(binding)
        videoPermission.attach(binding)
        reminders.attach(binding)
        bin.attach(binding)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = detach(nobodyWillAnswer = false)

    override fun onDetachedFromActivity() = detach(nobodyWillAnswer = true)

    private fun detach(nobodyWillAnswer: Boolean) {
        permission.detach(nobodyWillAnswer)
        videoPermission.detach(nobodyWillAnswer)
        reminders.detach(nobodyWillAnswer)
        bin.detach(nobodyWillAnswer)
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

    override fun permissionFacts() = permission.facts()

    override suspend fun requestPermission() = permission.request()

    override suspend fun listImages(
        beforeId: Long?,
        limit: Long,
    ) = withContext(background) { gallery.list(beforeId, limit.toInt()) }

    override suspend fun contentKey(id: Long) = withContext(background) { gallery.contentKey(id) }

    override fun privateFolder(): String = context.noBackupFilesDir.path

    override suspend fun thumbnail(
        id: Long,
        size: Long,
    ) = withContext(previews) { gallery.thumbnail(id, size.toInt()) }
}
