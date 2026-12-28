import AVFoundation
import Photos

/// Answers what only videos need. It never lets the system fetch anything from
/// iCloud. `PhotoLibrary` does the rest for videos as well.
final class VideoLibrary: IphoneVideoApi {
  func videoIds(albumId: String?) async throws -> [String] {
    await inBackground { PhotoLibrary.ids(of: .video, albumId: albumId) }
  }

  func videoBytes(id: String) async throws -> Int64? {
    guard let asset = await inBackground({ PHAsset.find(id) }) else { return nil }
    let options = PHVideoRequestOptions()
    options.isNetworkAccessAllowed = false
    options.version = .current
    // Otherwise a smaller copy of a video in iCloud could answer.
    options.deliveryMode = .highQualityFormat
    return await answer(orElse: nil) { answer in
      let number = PHImageManager.default().requestAVAsset(
        forVideo: asset, options: options
      ) { video, _, _ in
        let file = (video as? AVURLAsset)?.url
        let size = try? file?.resourceValues(forKeys: [.fileSizeKey]).fileSize
        answer.give(size.map { Int64($0) })
      }
      return { PHImageManager.default().cancelImageRequest(number) }
    }
  }
}
