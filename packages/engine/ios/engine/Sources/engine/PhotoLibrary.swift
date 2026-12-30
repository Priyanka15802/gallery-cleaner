import CryptoKit
import Flutter
import Photos
import UIKit

/// Talks to the iPhone's photo library. It never lets the system fetch anything
/// from iCloud, and it decides nothing.
final class PhotoLibrary: IphoneApi {
  private let reader = PhotoReader()

  func albums() async throws -> [AlbumRow] {
    await inBackground {
      var rows: [AlbumRow] = []
      PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil)
        .enumerateObjects { album, _, _ in
          rows.append(AlbumRow(id: album.localIdentifier, title: album.localizedTitle ?? ""))
        }
      return rows
    }
  }

  func imageIds(albumId: String?) async throws -> [String] {
    await inBackground { Self.ids(of: .image, albumId: albumId) }
  }

  /// The newest first.
  static func ids(of type: PHAssetMediaType, albumId: String?) -> [String] {
    let options = PHFetchOptions()
    options.predicate = NSPredicate(format: "mediaType == %d", type.rawValue)
    options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
    // Shared albums and images synced from a computer cannot be moved to the bin.
    options.includeAssetSourceTypes = .typeUserLibrary
    let found: PHFetchResult<PHAsset>
    if let albumId {
      guard
        let album = PHAssetCollection.fetchAssetCollections(
          withLocalIdentifiers: [albumId], options: nil
        ).firstObject
      else { return [] }
      found = PHAsset.fetchAssets(in: album, options: options)
    } else {
      found = PHAsset.fetchAssets(with: options)
    }
    var ids: [String] = []
    ids.reserveCapacity(found.count)
    found.enumerateObjects { asset, _, _ in ids.append(asset.localIdentifier) }
    return ids
  }

  func images(ids: [String], known: [String: Int64]) async throws -> [PhotoRow] {
    await inBackground {
      var rows: [PhotoRow] = []
      PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
        .enumerateObjects { asset, _, _ in
          autoreleasepool {
            rows.append(Self.row(asset, knownChange: known[asset.localIdentifier]))
          }
        }
      return rows
    }
  }

  private static func row(_ asset: PHAsset, knownChange: Int64?) -> PhotoRow {
    // An image without a date has always been there, as far as we know.
    let taken = Int64(asset.creationDate?.timeIntervalSince1970 ?? 0)
    // `modificationDate` alone also moves when an image becomes a favourite.
    let edited = asset.hasAdjustments ? asset.modificationDate : nil
    let changed = edited.map { Int64($0.timeIntervalSince1970) } ?? taken
    let isUnchanged = changed == knownChange
    let resource = isUnchanged ? nil : asset.currentFile
    return PhotoRow(
      id: asset.localIdentifier,
      name: resource?.name,
      bytes: resource?.knownSize,
      width: Int64(asset.pixelWidth),
      height: Int64(asset.pixelHeight),
      takenAtSeconds: taken,
      changedAtSeconds: changed,
      isFavourite: asset.isFavorite,
      isScreenshot: asset.mediaSubtypes.contains(.photoScreenshot),
      hasCameraExtras: !asset.mediaSubtypes.isDisjoint(with: [
        .photoLive, .photoPanorama, .photoHDR, .photoDepthEffect,
        .videoHighFrameRate, .videoTimelapse, .videoCinematic,
      ]) || asset.burstIdentifier != nil,
      isUnchanged: isUnchanged
    )
  }

  func contentKey(id: String) async throws -> FlutterStandardTypedData? {
    guard let resource = await inBackground({ PHAsset.find(id)?.currentFile }) else { return nil }
    var hash = SHA256()
    let end = await resource.readOnPhone { hash.update(data: $0) }
    return end == .whole ? FlutterStandardTypedData(bytes: Data(hash.finalize())) : nil
  }

  func read(id: String, side: Int64, previewSide: Int64) async throws -> PhotoReading? {
    let (id, still) = Still.split(id)
    guard let asset = await inBackground({ PHAsset.find(id) }) else { return nil }
    return try await withoutChipIfAway { onProcessor in
      try await self.reader.read(
        asset, still: still, side: Int(side), previewSide: Int(previewSide),
        onProcessor: onProcessor)
    }
  }

  func findPeople(id: String, side: Int64, part: Double) async throws -> FoundPeople? {
    let (id, still) = Still.split(id)
    guard let asset = await inBackground({ PHAsset.find(id) }) else { return nil }
    return try await withoutChipIfAway { onProcessor in
      try await self.reader.findPeople(
        asset, still: still, side: Int(side), part: part, onProcessor: onProcessor)
    }
  }

  /// [look] is told whether to leave the graphics chip alone.
  private func withoutChipIfAway<T>(_ look: (Bool) async throws -> T) async throws -> T {
    let presence = Presence.shared
    let isAway = await presence.isAway
    let timesLeft = await presence.timesLeft
    do {
      return try await look(isAway)
    } catch {
      // While the person is elsewhere, for example on a call, the phone keeps its
      // graphics chip from us. That says nothing about the image, so try once more.
      guard await presence.timesLeft != timesLeft else { throw error }
    }
    do {
      return try await look(true)
    } catch {
      await presence.untilBack()
      return try await look(false)
    }
  }

  func thumbnail(id: String, size: Int64) async throws -> FlutterStandardTypedData? {
    guard let asset = await inBackground({ PHAsset.find(id) }),
      let image = await asset.imageOnPhone(side: Int(size))
    else { return nil }
    return await inBackground {
      let data = image.isSeeThrough ? image.pngData() : image.jpegData(compressionQuality: 0.85)
      return data.map { FlutterStandardTypedData(bytes: $0) }
    }
  }

  func moveToRecentlyDeleted(ids: [String]) async throws -> [String]? {
    let assets: [PHAsset] = await inBackground {
      var assets: [PHAsset] = []
      PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
        .enumerateObjects { asset, _, _ in
          // One that may not be deleted would make the system refuse them all.
          if asset.canPerform(.delete) { assets.append(asset) }
        }
      return assets
    }
    if assets.isEmpty { return [] }
    do {
      try await PHPhotoLibrary.shared().performChanges {
        PHAssetChangeRequest.deleteAssets(assets as NSArray)
      }
    } catch let error as PHPhotosError where error.code == .userCancelled {
      return nil
    }
    return assets.map(\.localIdentifier)
  }
}

/// Runs slow work away from the screen's own thread.
func inBackground<T>(_ work: @escaping () -> T) async -> T {
  await withCheckedContinuation { done in
    DispatchQueue.global(qos: .userInitiated).async { done.resume(returning: work()) }
  }
}

extension PHAsset {
  static func find(_ id: String) -> PHAsset? {
    fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject
  }

  /// The file of the image or video as the person sees it, with their edits.
  var currentFile: PHAssetResource? {
    let resources = PHAssetResource.assetResources(for: self)
    let original: PHAssetResourceType = mediaType == .video ? .video : .photo
    let edited: PHAssetResourceType = mediaType == .video ? .fullSizeVideo : .fullSizePhoto
    let wanted = hasAdjustments ? [edited, original] : [original]
    return wanted.lazy.compactMap { type in resources.first { $0.type == type } }.first
  }

  /// The best copy that is on the phone, with a longer side of about [side].
  /// When the original is only in iCloud, that is a smaller one.
  func imageOnPhone(side: Int) async -> UIImage? {
    switch await request(side: side, mode: .highQualityFormat) {
    case .some(.some(let image)): return image
    case .some(.none): return await request(side: side, mode: .fastFormat) ?? nil
    // The phone does not answer. Asking again would only double the wait.
    case .none: return nil
    }
  }

  /// These two modes answer once, with nil inside when there is no such image. Nil outside
  /// means that no answer came.
  private func request(side: Int, mode: PHImageRequestOptionsDeliveryMode) async -> UIImage?? {
    let options = PHImageRequestOptions()
    options.isNetworkAccessAllowed = false
    options.deliveryMode = mode
    options.resizeMode = .exact
    return await answer(orElse: nil) { answer in
      let number = PHImageManager.default().requestImage(
        for: self,
        targetSize: CGSize(width: side, height: side),
        contentMode: .aspectFit,
        options: options
      ) { image, _ in answer.give(.some(image)) }
      return { PHImageManager.default().cancelImageRequest(number) }
    }
  }
}

extension PHAssetResource {
  /// Some libraries hold images without a name, although Swift says that
  /// cannot be. Reading it as an optional avoids a crash.
  var name: String? {
    let name: String? = originalFilename
    return name
  }

  /// `dataSize` is public from iOS 27 on. Asking for it by name lets Xcode 26,
  /// which does not know it, build this as well.
  var knownSize: Int64? {
    guard #available(iOS 27.0, *), responds(to: NSSelectorFromString("dataSize")) else {
      return nil
    }
    return (value(forKey: "dataSize") as? NSNumber)?.int64Value
  }

  enum ReadEnd {
    case whole
    /// It is not on the phone, or cannot be read to the end.
    case failed
    /// The phone has gone quiet.
    case noAnswer
  }

  /// Hands over the file piece by piece. A long video may take its time, as long as the
  /// pieces keep coming.
  func readOnPhone(_ piece: @escaping (Data) -> Void) async -> ReadEnd {
    let options = PHAssetResourceRequestOptions()
    options.isNetworkAccessAllowed = false
    return await answer(orElse: .noAnswer) { answer in
      let number = PHAssetResourceManager.default().requestData(
        for: self, options: options,
        dataReceivedHandler: { data in answer.goesOn { piece(data) } }
      ) { error in answer.give(error == nil ? .whole : .failed) }
      return { PHAssetResourceManager.default().cancelDataRequest(number) }
    }
  }
}

extension UIImage {
  var isSeeThrough: Bool {
    switch cgImage?.alphaInfo {
    case nil, .some(.none), .noneSkipFirst, .noneSkipLast: return false
    default: return true
    }
  }
}
