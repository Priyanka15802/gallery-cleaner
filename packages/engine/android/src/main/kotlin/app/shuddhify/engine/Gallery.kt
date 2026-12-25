package app.shuddhify.engine

import android.content.ContentResolver
import android.content.ContentUris
import android.graphics.Bitmap
import android.net.Uri
import android.os.Bundle
import android.provider.MediaStore
import android.util.Size
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.security.MessageDigest

/**
 * Reads the phone's image library, or its [videos][collection]. Call it away from the main thread.
 */
internal class Gallery(
    private val resolver: ContentResolver,
    private val collection: Uri = MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL),
) {
    /** Images in the bin and unfinished downloads are left out by the system itself. */
    fun list(
        beforeId: Long?,
        limit: Int,
    ): List<GalleryRow> {
        val query =
            Bundle().apply {
                if (beforeId != null) {
                    putString(
                        ContentResolver.QUERY_ARG_SQL_SELECTION,
                        "${MediaStore.Images.Media._ID} < ?",
                    )
                    putStringArray(
                        ContentResolver.QUERY_ARG_SQL_SELECTION_ARGS,
                        arrayOf(beforeId.toString()),
                    )
                }
                putString(
                    ContentResolver.QUERY_ARG_SQL_SORT_ORDER,
                    "${MediaStore.Images.Media._ID} DESC",
                )
                putInt(ContentResolver.QUERY_ARG_LIMIT, limit)
            }
        val cursor =
            resolver.query(collection, COLUMNS, query, null)
                ?: throw IOException("The phone's image library did not answer.")
        return cursor.use {
            // An empty column reads as zero, or as null for text.
            buildList {
                while (size < limit && it.moveToNext()) {
                    add(
                        GalleryRow(
                            id = it.getLong(0),
                            folder = it.getString(1).orEmpty(),
                            name = it.getString(2).orEmpty(),
                            bytes = it.getLong(3),
                            width = it.getLong(4),
                            height = it.getLong(5),
                            addedAtSeconds = it.getLong(6),
                            changedAtSeconds = it.getLong(7),
                            isFavourite = it.getInt(8) == 1,
                        ),
                    )
                }
            }
        }
    }

    fun contentKey(id: Long): ByteArray? =
        try {
            resolver.openInputStream(ContentUris.withAppendedId(collection, id))?.use { file ->
                val digest = MessageDigest.getInstance("SHA-256")
                val part = ByteArray(PART_SIZE)
                while (true) {
                    val count = file.read(part)
                    if (count < 0) break
                    digest.update(part, 0, count)
                }
                digest.digest()
            }
        } catch (_: IOException) {
            // Deleted meanwhile, or damaged.
            null
        } catch (_: SecurityException) {
            // Not shared with us any more.
            null
        }

    fun thumbnail(
        id: Long,
        size: Int,
    ): ByteArray? {
        val bitmap =
            try {
                resolver.loadThumbnail(ContentUris.withAppendedId(collection, id), Size(size, size), null)
            } catch (_: IOException) {
                // Deleted meanwhile, not shared with us, or damaged.
                return null
            } catch (_: SecurityException) {
                // Not shared with us any more.
                return null
            }
        val format = if (bitmap.hasAlpha()) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG
        val out = ByteArrayOutputStream()
        bitmap.compress(format, JPEG_QUALITY, out)
        bitmap.recycle()
        return out.toByteArray()
    }

    private companion object {
        const val JPEG_QUALITY = 85
        const val PART_SIZE = 64 * 1024

        val COLUMNS =
            arrayOf(
                MediaStore.Images.Media._ID,
                MediaStore.Images.Media.RELATIVE_PATH,
                MediaStore.Images.Media.DISPLAY_NAME,
                MediaStore.Images.Media.SIZE,
                MediaStore.Images.Media.WIDTH,
                MediaStore.Images.Media.HEIGHT,
                MediaStore.Images.Media.DATE_ADDED,
                MediaStore.Images.Media.DATE_MODIFIED,
                MediaStore.Images.Media.IS_FAVORITE,
            )
    }
}
