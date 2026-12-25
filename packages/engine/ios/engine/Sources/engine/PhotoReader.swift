import CryptoKit
import Flutter
import ImageIO
import Photos
import UIKit
import Vision

/// Opens an image once and collects everything the rules may want to know.
/// Apple's Vision does the looking, all on the phone.
final class PhotoReader {
  /// With [onProcessor] it leaves the graphics chip alone, which only the app on the
  /// screen may use. That is slower.
  func read(
    _ asset: PHAsset, side: Int, previewSide: Int, onProcessor: Bool
  ) async throws -> PhotoReading? {
    var data = Data()
    var isOnPhone = false
    if let resource = asset.currentFile {
      isOnPhone = await resource.readOnPhone { data.append($0) }
    }
    // Damaged when the file is here and cannot be opened.
    let small = isOnPhone ? nil : await asset.imageOnPhone(side: side)
    if !isOnPhone && small == nil { return nil }
    let file = isOnPhone ? data : nil
    let isFavourite = asset.isFavorite

    return try await withCheckedThrowingContinuation { done in
      DispatchQueue.global(qos: .userInitiated).async {
        done.resume(
          with: Result {
            try autoreleasepool {
              try Self.look(
                file: file, small: small, isFavourite: isFavourite,
                side: side, previewSide: previewSide, onProcessor: onProcessor)
            }
          })
      }
    }
  }

  private static func look(
    file: Data?, small: UIImage?, isFavourite: Bool, side: Int, previewSide: Int,
    onProcessor: Bool
  ) throws -> PhotoReading? {
    let source = file.flatMap { CGImageSourceCreateWithData($0 as CFData, nil) }
    let opened = source.flatMap { decode($0, side: side) } ?? small?.cgImage
    // On white and the right way up, so that everything below sees one picture.
    guard let opened, let image = draw(opened, turned: source == nil ? small : nil, side: side),
      let preview = draw(image.picture, turned: nil, side: previewSide)
    else { return nil }

    let faces = VNDetectFaceRectanglesRequest()
    let areas = VNDetectTextRectanglesRequest()
    let labels = VNClassifyImageRequest()
    let words = VNRecognizeTextRequest()
    words.recognitionLevel = .accurate
    words.usesLanguageCorrection = true
    words.recognitionLanguages = try languages(of: words)
    let requests: [VNImageBasedRequest] = [faces, areas, labels, words]
    #if targetEnvironment(simulator)
      // The simulator has no chip for this.
      requests.forEach(useProcessor)
    #else
      if onProcessor { requests.forEach(useProcessor) }
    #endif
    // When one fails, the image counts as not looked at. "No face found" must
    // never stand for "nobody looked".
    try VNImageRequestHandler(cgImage: image.picture).perform(requests)

    return PhotoReading(
      isFavourite: isFavourite,
      file: file.map { details($0, source) },
      faces: (faces.results ?? []).map { box($0.boundingBox) },
      lines: (words.results ?? []).compactMap { line in
        line.topCandidates(1).first.map {
          ReadLine(
            text: $0.string, confidence: Double($0.confidence), box: box(line.boundingBox))
        }
      },
      textAreas: (areas.results ?? []).map { box($0.boundingBox) },
      hindiLines: hindi(image.picture, onProcessor: onProcessor),
      labels: (labels.results ?? []).filter { $0.confidence >= 0.1 }.map {
        ImageLabel(name: $0.identifier, confidence: Double($0.confidence))
      },
      previewWidth: Int64(preview.picture.width),
      previewHeight: Int64(preview.picture.height),
      previewRgba: FlutterStandardTypedData(bytes: preview.rgba)
    )
  }

  /// English, and Hindi on the day Apple adds it.
  private static func languages(of request: VNRecognizeTextRequest) throws -> [String] {
    let hindi = try request.supportedRecognitionLanguages().filter { $0.hasPrefix("hi") }
    return ["en-US"] + hindi
  }

  private static func useProcessor(_ request: VNRequest) {
    guard #available(iOS 17.0, *) else {
      request.usesCPUOnly = true
      return
    }
    let processor = MLComputeDevice.allComputeDevices.first {
      if case .cpu = $0 { return true } else { return false }
    }
    if let processor { request.setComputeDevice(processor, for: .main) }
  }

  /// Nil when the models cannot run. Then the rest of the reading still counts.
  private static func hindi(_ picture: CGImage, onProcessor: Bool) -> [ReadLine]? {
    do {
      let reader = onProcessor ? HindiReader.onProcessor : HindiReader.shared
      return try reader.read(picture).map { line in
        ReadLine(
          text: line.text, confidence: line.confidence,
          box: FoundBox(
            left: line.box.minX / Double(picture.width),
            top: line.box.minY / Double(picture.height),
            right: line.box.maxX / Double(picture.width),
            bottom: line.box.maxY / Double(picture.height)))
      }
    } catch {
      NSLog("The Hindi reader failed: \(error)")
      return nil
    }
  }

  /// Reduces while decoding, so that a large photo never fills the memory.
  private static func decode(_ source: CGImageSource, side: Int) -> CGImage? {
    CGImageSourceCreateThumbnailAtIndex(
      source, CGImageSourceGetPrimaryImageIndex(source),
      [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: side,
      ] as CFDictionary)
  }

  /// Plain sRGB with four bytes for each pixel, see-through parts on white.
  /// [turned] is the same picture with a note on which way is up.
  private static func draw(
    _ picture: CGImage, turned: UIImage?, side: Int
  ) -> (picture: CGImage, rgba: Data)? {
    var width = picture.width
    var height = picture.height
    if let turned {
      width = Int((turned.size.width * turned.scale).rounded())
      height = Int((turned.size.height * turned.scale).rounded())
    }
    let scale = min(1, Double(side) / Double(max(width, height)))
    let size = CGRect(
      x: 0, y: 0, width: max(1, (Double(width) * scale).rounded()),
      height: max(1, (Double(height) * scale).rounded()))
    let bytesPerRow = Int(size.width) * 4
    guard
      let context = CGContext(
        data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
        bytesPerRow: bytesPerRow, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else { return nil }
    context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.fill(size)
    context.interpolationQuality = .high
    if let turned {
      context.translateBy(x: 0, y: size.height)
      context.scaleBy(x: 1, y: -1)
      UIGraphicsPushContext(context)
      turned.draw(in: size)
      UIGraphicsPopContext()
    } else {
      context.draw(picture, in: size)
    }
    guard let drawn = context.makeImage(), let memory = context.data else { return nil }
    return (drawn, Data(bytes: memory, count: bytesPerRow * Int(size.height)))
  }

  private static func details(_ file: Data, _ source: CGImageSource?) -> PhotoFile {
    let all =
      source.flatMap {
        CGImageSourceCopyPropertiesAtIndex($0, CGImageSourceGetPrimaryImageIndex($0), nil)
      } as? [CFString: Any]
    let tiff = all?[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
    let exif = all?[kCGImagePropertyExifDictionary] as? [CFString: Any]
    return PhotoFile(
      bytes: Int64(file.count),
      contentKey: FlutterStandardTypedData(bytes: Data(SHA256.hash(data: file))),
      cameraMake: tiff?[kCGImagePropertyTIFFMake] as? String,
      cameraModel: tiff?[kCGImagePropertyTIFFModel] as? String,
      hasExposure: exif?[kCGImagePropertyExifExposureTime] != nil
        || exif?[kCGImagePropertyExifFNumber] != nil
    )
  }

  /// Vision counts from the bottom, we count from the top.
  private static func box(_ found: CGRect) -> FoundBox {
    FoundBox(
      left: found.minX, top: 1 - found.maxY, right: found.maxX, bottom: 1 - found.minY)
  }
}
