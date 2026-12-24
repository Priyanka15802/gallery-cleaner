package app.shuddhify.engine

import android.app.Activity
import android.app.PendingIntent
import android.content.ContentResolver
import android.content.ContentUris
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.MediaStore
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.io.IOException

/** Moves images in and out of the phone's bin. The phone asks the person every time. */
internal class Bin(
    private val resolver: ContentResolver,
) : BinApi,
    PluginRegistry.ActivityResultListener {
    private val images = MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
    private var binding: ActivityPluginBinding? = null
    private var question: CompletableDeferred<BinAnswer>? = null

    // The phone shows one question at a time.
    private val oneAtATime = Mutex()

    fun attach(newBinding: ActivityPluginBinding) {
        binding = newBinding
        newBinding.addActivityResultListener(this)
    }

    /** With [nobodyWillAnswer], the screen is gone for good and the answer will not reach us. */
    fun detach(nobodyWillAnswer: Boolean) {
        binding?.removeActivityResultListener(this)
        binding = null
        if (nobodyWillAnswer) finish(BinAnswer.NO_ANSWER)
    }

    override suspend fun look(ids: List<Long>): List<BinRow> =
        withContext(Dispatchers.IO) { ids.chunked(LOOK_SIZE).flatMap(::lookAtSome) }

    override suspend fun moveIn(ids: List<Long>) =
        ask(ids) { MediaStore.createTrashRequest(resolver, it, true) }

    override suspend fun bringBack(ids: List<Long>) =
        ask(ids) { MediaStore.createTrashRequest(resolver, it, false) }

    override suspend fun deleteForGood(ids: List<Long>) =
        ask(ids) { MediaStore.createDeleteRequest(resolver, it) }

    private suspend fun ask(
        ids: List<Long>,
        request: (List<Uri>) -> PendingIntent,
    ): BinAnswer =
        oneAtATime.withLock {
            val uris = ids.map { ContentUris.withAppendedId(images, it) }
            val sender = withContext(Dispatchers.IO) { request(uris).intentSender }
            val activity = binding?.activity ?: return@withLock BinAnswer.NO_ANSWER
            val open = CompletableDeferred<BinAnswer>()
            question = open
            try {
                activity.startIntentSenderForResult(sender, REQUEST_CODE, null, 0, 0, 0)
                open.await()
            } finally {
                question = null
            }
        }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ): Boolean {
        if (requestCode != REQUEST_CODE) return false
        finish(if (resultCode == Activity.RESULT_OK) BinAnswer.YES else BinAnswer.NO)
        return true
    }

    private fun finish(answer: BinAnswer) {
        question?.complete(answer)
    }

    private fun lookAtSome(ids: List<Long>): List<BinRow> {
        val query =
            Bundle().apply {
                // Numbers only, so they can stand in the question itself.
                putString(
                    ContentResolver.QUERY_ARG_SQL_SELECTION,
                    "${MediaStore.Images.Media._ID} IN (${ids.joinToString(",")})",
                )
                putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_INCLUDE)
            }
        val cursor =
            resolver.query(images, COLUMNS, query, null)
                ?: throw IOException("The phone's image library did not answer.")
        return cursor.use {
            buildList {
                while (it.moveToNext()) {
                    add(
                        BinRow(
                            id = it.getLong(0),
                            name = it.getString(1).orEmpty(),
                            bytes = it.getLong(2),
                            inBin = it.getInt(3) == 1,
                        ),
                    )
                }
            }
        }
    }

    private companion object {
        const val REQUEST_CODE = 0x5349
        const val LOOK_SIZE = 500

        val COLUMNS =
            arrayOf(
                MediaStore.Images.Media._ID,
                MediaStore.Images.Media.DISPLAY_NAME,
                MediaStore.Images.Media.SIZE,
                MediaStore.Images.Media.IS_TRASHED,
            )
    }
}
