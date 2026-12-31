package app.shuddhify.engine

import android.app.Activity
import android.app.PendingIntent
import android.content.ContentResolver
import android.content.ContentUris
import android.content.Intent
import android.database.Cursor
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

/** Moves images and videos in and out of the phone's bin. The phone asks the person every time. */
internal class Bin(
    private val resolver: ContentResolver,
) : BinApi,
    PluginRegistry.ActivityResultListener {
    private val files = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL)
    private val images = MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
    private val videos = MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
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
        withContext(Dispatchers.IO) {
            lookAt(ids) {
                BinRow(
                    id = it.getLong(0),
                    name = it.getString(1).orEmpty(),
                    bytes = it.getLong(2),
                    inBin = it.getInt(3) == 1,
                    isFavourite = it.getInt(5) == 1,
                )
            }
        }

    override suspend fun allInside(): List<InsideRow> =
        withContext(Dispatchers.IO) {
            val query = Bundle().apply { putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_ONLY) }
            val cursor =
                resolver.query(images, INSIDE_COLUMNS, query, null)
                    ?: throw IOException("The phone's image library did not answer.")
            cursor.use {
                buildList {
                    while (it.moveToNext()) {
                        add(
                            InsideRow(
                                id = it.getLong(0),
                                folder = it.getString(1).orEmpty(),
                                name = it.getString(2).orEmpty(),
                                addedAtSeconds = it.getLong(3),
                            ),
                        )
                    }
                }
            }
        }

    override suspend fun moveIn(ids: List<Long>) =
        ask(ids) { MediaStore.createTrashRequest(resolver, it, true) }

    override suspend fun bringBack(ids: List<Long>) =
        ask(ids) { MediaStore.createTrashRequest(resolver, it, false) }

    override suspend fun deleteForGood(ids: List<Long>): BinAnswer {
        // The phone would delete an image from the gallery just the same.
        val inBin =
            withContext(Dispatchers.IO) {
                lookAt(ids) { if (it.getInt(3) == 1) it.getLong(0) else null }.filterNotNull()
            }
        // An empty question is an error to the phone.
        if (inBin.isEmpty()) return BinAnswer.YES
        return ask(inBin) { MediaStore.createDeleteRequest(resolver, it) }
    }

    private suspend fun ask(
        ids: List<Long>,
        request: (List<Uri>) -> PendingIntent,
    ): BinAnswer =
        oneAtATime.withLock {
            val sender = withContext(Dispatchers.IO) { request(addresses(ids)).intentSender }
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

    /** The phone takes the address of an image or a video here, not that of a plain file. */
    private fun addresses(ids: List<Long>): List<Uri> {
        val areVideos =
            lookAt(ids) { it.getLong(0) to (it.getInt(4) == VIDEO) }.toMap()
        return ids.map {
            ContentUris.withAppendedId(if (areVideos[it] == true) videos else images, it)
        }
    }

    /** Images and videos share one set of numbers, so one question finds both. */
    private fun <T> lookAt(
        ids: List<Long>,
        read: (Cursor) -> T,
    ): List<T> = ids.chunked(LOOK_SIZE).flatMap { lookAtSome(it, read) }

    private fun <T> lookAtSome(
        ids: List<Long>,
        read: (Cursor) -> T,
    ): List<T> {
        val query =
            Bundle().apply {
                // Numbers only, so they can stand in the question itself.
                putString(
                    ContentResolver.QUERY_ARG_SQL_SELECTION,
                    "${MediaStore.Files.FileColumns._ID} IN (${ids.joinToString(",")}) AND " +
                        "${MediaStore.Files.FileColumns.MEDIA_TYPE} IN ($IMAGE,$VIDEO)",
                )
                putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_INCLUDE)
            }
        val cursor =
            resolver.query(files, COLUMNS, query, null)
                ?: throw IOException("The phone's image library did not answer.")
        return cursor.use {
            buildList {
                while (it.moveToNext()) add(read(it))
            }
        }
    }

    private companion object {
        const val REQUEST_CODE = 0x5349
        const val LOOK_SIZE = 500
        const val IMAGE = MediaStore.Files.FileColumns.MEDIA_TYPE_IMAGE
        const val VIDEO = MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO

        val INSIDE_COLUMNS =
            arrayOf(
                MediaStore.Images.Media._ID,
                MediaStore.Images.Media.RELATIVE_PATH,
                MediaStore.Images.Media.DISPLAY_NAME,
                MediaStore.Images.Media.DATE_ADDED,
            )

        val COLUMNS =
            arrayOf(
                MediaStore.Files.FileColumns._ID,
                MediaStore.Files.FileColumns.DISPLAY_NAME,
                MediaStore.Files.FileColumns.SIZE,
                MediaStore.Files.FileColumns.IS_TRASHED,
                MediaStore.Files.FileColumns.MEDIA_TYPE,
                MediaStore.Files.FileColumns.IS_FAVORITE,
            )
    }
}
