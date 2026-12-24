package app.shuddhify.engine

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.CompletableDeferred
import java.io.File

/** Reads the photo permission and shows the system's question. Dart decides what the facts mean. */
internal class PhotoPermission(
    private val context: Context,
) : PluginRegistry.RequestPermissionsResultListener {
    private var binding: ActivityPluginBinding? = null

    // Two calls at once share one question.
    private var question: CompletableDeferred<Unit>? = null

    // Android does not remember these for us. They live outside the phone's backup, because
    // a phone restored from one has not been asked yet.
    private val asked = File(context.noBackupFilesDir, "photo_permission_asked")
    private val refused = File(context.noBackupFilesDir, "photo_permission_refused")

    private val fullPermission =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_IMAGES
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }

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

    fun facts(): PermissionFacts {
        val all = isGranted(fullPermission)
        val selected =
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE &&
                isGranted(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED)
        val wouldExplain = binding?.activity?.shouldShowRequestPermissionRationale(fullPermission)
        if (all || selected) {
            refused.delete()
        } else if (wouldExplain == true) {
            refused.createNewFile()
        }
        return PermissionFacts(
            all = all,
            selected = selected,
            asked = asked.exists(),
            refused = refused.exists(),
            wouldExplain = wouldExplain,
        )
    }

    suspend fun request(): PermissionFacts {
        // Notes an earlier refusal before the question changes the answer.
        val before = facts()
        val activity = binding?.activity
        if (activity == null || before.all) return before
        val open = question ?: CompletableDeferred<Unit>().also {
            question = it
            activity.requestPermissions(permissions(), REQUEST_CODE)
        }
        open.await()
        return facts()
    }

    private fun permissions() =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            arrayOf(fullPermission, Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED)
        } else {
            arrayOf(fullPermission)
        }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_CODE) return false
        // Empty means the question was interrupted, not answered.
        if (grantResults.isNotEmpty()) asked.createNewFile()
        finishQuestion()
        return true
    }

    private fun finishQuestion() {
        question?.complete(Unit)
        question = null
    }

    private fun isGranted(permission: String) =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    private companion object {
        const val REQUEST_CODE = 0x5348
    }
}
