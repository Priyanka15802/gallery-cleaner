import AVFoundation
import Photos
import UIKit

/// Answers what only videos need. It never lets the system fetch anything from
/// iCloud. `PhotoLibrary` does the rest for videos as well.
final class VideoLibrary: IphoneVideoApi {
  func videoIds(albumId: String?) async throws -> [String] {
    await inBackground { PhotoLibrary.ids(of: .video, albumId: albumId) }
  }

  func videoBytes(id: String) async throws -> Int64? {
    guard let asset = await inBackground({ PHAsset.find(id) }) else { return nil }
    return await asset.videoOnPhone { video in
      let file = (video as? AVURLAsset)?.url
      let size = try? file?.resourceValues(forKeys: [.fileSizeKey]).fileSize
      return size.map { Int64($0) }
    }
  }
}

/// A video's id with which of its still pictures is meant, as `stillOf` in
/// `video_look.dart` writes it.
enum Still {
  private static let mark = "#still="

  enum Place {
    /// The one that the phone keeps.
    case preview
    /// From 0 to 1 through the video.
    case at(Double)
  }

  /// The id without the still, and nil for the id of an image.
  static func split(_ id: String) -> (id: String, place: Place?) {
    guard let found = id.range(of: Self.mark) else { return (id, nil) }
    let place = Double(id[found.upperBound...]).map { Place.at($0) } ?? .preview
    return (String(id[..<found.lowerBound]), place)
  }
}

extension PHAsset {
  /// Hands over the video, and nil when it is only in iCloud.
  func videoOnPhone<T>(_ use: @escaping (AVAsset?) -> T?) async -> T? {
    let options = PHVideoRequestOptions()
    options.isNetworkAccessAllowed = false
    options.version = .current
    // Otherwise a smaller copy of a video in iCloud could answer.
    options.deliveryMode = .highQualityFormat
    return await answer(orElse: nil) { answer in
      let number = PHImageManager.default().requestAVAsset(
        forVideo: self, options: options
      ) { video, _, _ in answer.give(use(video)) }
      return { PHImageManager.default().cancelImageRequest(number) }
    }
  }

  /// A still picture of this video, the right way up, with a longer side of at most
  /// [side]. Nothing is written to a file. Nil when it cannot be read.
  func still(_ place: Still.Place, side: Int) async -> UIImage? {
    guard case .at(let share) = place else { return await imageOnPhone(side: side) }
    guard let video = await videoOnPhone({ $0 }),
      let length = try? await video.load(.duration), length.seconds > 0
    else { return nil }
    let maker = AVAssetImageGenerator(asset: video)
    maker.appliesPreferredTrackTransform = true
    maker.maximumSize = CGSize(width: side, height: side)
    // Never the nearest one that is easy to read: a short video often has only one of
    // those, at the beginning, and its end would never be seen.
    maker.requestedTimeToleranceBefore = .zero
    maker.requestedTimeToleranceAfter = .zero
    let time = CMTime(seconds: length.seconds * share, preferredTimescale: 600)
    if let picture = try? await maker.image(at: time).image { return UIImage(cgImage: picture) }
    // Sound can go on after the last picture.
    let earlier = CMTime(seconds: max(0, time.seconds - 0.5), preferredTimescale: 600)
    return (try? await maker.image(at: earlier).image).map { UIImage(cgImage: $0) }
  }
}
