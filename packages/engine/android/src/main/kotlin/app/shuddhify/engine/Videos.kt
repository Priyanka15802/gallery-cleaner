package app.shuddhify.engine

import android.content.ContentResolver
import android.provider.MediaStore
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.withContext

/** Answers questions about videos. They are listed and read the same way as images. */
internal class Videos(
    resolver: ContentResolver,
    private val permission: PhotoPermission,
    private val background: CoroutineDispatcher,
) : VideoPhoneApi {
    private val gallery =
        Gallery(resolver, MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL))

    override fun permissionFacts() = permission.facts().forVideos()

    override suspend fun requestPermission() = permission.request().forVideos()

    override suspend fun list(
        beforeId: Long?,
        limit: Long,
    ) = withContext(background) {
        gallery.list(beforeId, limit.toInt()).map {
            VideoRow(
                id = it.id,
                folder = it.folder,
                name = it.name,
                bytes = it.bytes,
                width = it.width,
                height = it.height,
                addedAtSeconds = it.addedAtSeconds,
                changedAtSeconds = it.changedAtSeconds,
                isFavourite = it.isFavourite,
            )
        }
    }

    override suspend fun contentKey(id: Long) = withContext(background) { gallery.contentKey(id) }

    override suspend fun thumbnail(
        id: Long,
        size: Long,
    ) = withContext(background) { gallery.thumbnail(id, size.toInt()) }

    private fun PermissionFacts.forVideos() =
        VideoPermissionFacts(
            all = all,
            selected = selected,
            asked = asked,
            refused = refused,
            wouldExplain = wouldExplain,
        )
}
