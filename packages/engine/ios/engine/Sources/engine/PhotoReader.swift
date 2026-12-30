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
    _ asset: PHAsset, still: Still.Place?, side: Int, previewSide: Int, onProcessor: Bool
  ) async throws -> PhotoReading? {
    let isFavourite = asset.isFavorite
    return try await open(asset, still: still, side: side) { file, small in
      try Self.look(
        file: file, small: small, isFavourite: isFavourite,
        side: side, previewSide: previewSide, onProcessor: onProcessor)
    }
  }

  /// The second look, before an image is ticked. It wants only people, on a larger
  /// picture, and also finds those whose face cannot be seen.
  func findPeople(
    _ asset: PHAsset, still: Still.Place?, side: Int, part: Double, onProcessor: Bool
  ) async throws -> FoundPeople? {
    try await open(asset, still: still, side: side) { file, small in
      let enough = file.map { Self.sideForPeople($0, side: side) } ?? side
      guard let image = Self.picture(file: file, small: small, side: enough) else { return nil }
      let whole = CGRect(x: 0, y: 0, width: image.width, height: image.height)
      var found = try Self.people(on: image, in: whole, onProcessor: onProcessor)
      // Vision makes every picture small before it looks. A part of it stays larger.
      for place in Self.parts(of: image, share: part) {
        if !found.faces.isEmpty || !found.bodies.isEmpty { break }
        found = try autoreleasepool {
          try Self.people(on: image, in: place, onProcessor: onProcessor)
        }
      }
      return found
    }
  }

  /// The people in one part of the image. Their places are those on the whole image.
  private static func people(
    on image: CGImage, in part: CGRect, onProcessor: Bool
  ) throws -> FoundPeople {
    // Nil would mean that the part lies outside. That must not pass for "nobody there".
    guard let picture = image.cropping(to: part) else { throw CocoaError(.featureUnsupported) }
    let faces = VNDetectFaceRectanglesRequest()
    let upperBodies = VNDetectHumanRectanglesRequest()
    upperBodies.upperBodyOnly = true
    let wholeBodies = VNDetectHumanRectanglesRequest()
    wholeBodies.upperBodyOnly = false
    try perform([faces, upperBodies, wholeBodies], on: picture, onProcessor: onProcessor)
    let x = Double(part.minX) / Double(image.width)
    let y = Double(part.minY) / Double(image.height)
    let width = Double(part.width) / Double(image.width)
    let height = Double(part.height) / Double(image.height)
    func placed(_ found: CGRect) -> FoundBox {
      let inPart = box(found)
      return FoundBox(
        left: x + inPart.left * width, top: y + inPart.top * height,
        right: x + inPart.right * width, bottom: y + inPart.bottom * height)
    }
    return FoundPeople(
      faces: (faces.results ?? []).map { placed($0.boundingBox) },
      bodies: ((upperBodies.results ?? []) + (wholeBodies.results ?? [])).map {
        placed($0.boundingBox)
      })
  }

  /// Squares that together show the whole image, as in Android's `SafetyReader`: each has
  /// [share] of the longer side, or less on a long, narrow image. None for a share of 1.
  private static func parts(of image: CGImage, share: Double) -> [CGRect] {
    if share >= 1 { return [] }
    let long = Double(max(image.width, image.height))
    let short = Double(min(image.width, image.height))
    let side = max(min(long * share, short), long * smallestPart).rounded()
    let width = min(Int(side), image.width)
    let height = min(Int(side), image.height)
    return starts(image.height, height).flatMap { top in
      starts(image.width, width).map { left in
        CGRect(x: left, y: top, width: width, height: height)
      }
    }
  }

  /// Where parts of this [size] begin, so that someone on an edge is whole in one of them.
  private static func starts(_ length: Int, _ size: Int) -> [Int] {
    let rest = Double(length - size)
    let steps = Int((rest / (Double(size) * (1 - overlap))).rounded(.up))
    if steps == 0 { return [0] }
    return (0...steps).map { Int((rest * Double($0) / Double(steps)).rounded()) }
  }

  /// How much of one part the next one shows again, at least.
  private static let overlap = 0.25

  /// Keeps the number of parts small on an image that is extremely long.
  private static let smallestPart = 0.1

  /// The longer side to reduce to. A panorama that is reduced like any other photo leaves
  /// nothing of the people on it, so its shorter side counts too, as long as it takes no more
  /// memory than a square photo.
  private static func sideForPeople(_ file: Data, side: Int) -> Int {
    guard let source = CGImageSourceCreateWithData(file as CFData, nil),
      let all = CGImageSourceCopyPropertiesAtIndex(
        source, CGImageSourceGetPrimaryImageIndex(source), nil) as? [CFString: Any],
      let width = (all[kCGImagePropertyPixelWidth] as? NSNumber)?.doubleValue,
      let height = (all[kCGImagePropertyPixelHeight] as? NSNumber)?.doubleValue,
      width > 0, height > 0
    else { return side }
    let long = max(width, height)
    let short = min(width, height)
    let measure = min(long, max(short * 2, (long * short).squareRoot()))
    return Int((Double(side) * long / measure).rounded())
  }

  /// Gives [look] the file, or a smaller copy when the file is not on the phone. Of a video,
  /// it gives the [still] picture in place of that copy.
  func open<T>(
    _ asset: PHAsset, still: Still.Place? = nil, side: Int,
    look: @escaping (Data?, UIImage?) throws -> T?
  ) async throws -> T? {
    var data = Data()
    var isOnPhone = false
    if still == nil, let resource = asset.currentFile {
      switch await resource.readOnPhone({ data.append($0) }) {
      case .whole: isOnPhone = true
      case .failed: break
      case .noAnswer: return nil
      }
    }
    // Damaged when the file is here and cannot be opened.
    let small: UIImage?
    if let still {
      small = await asset.still(still, side: side)
    } else {
      small = isOnPhone ? nil : await asset.imageOnPhone(side: side)
    }
    if !isOnPhone && small == nil { return nil }
    let file = isOnPhone ? data : nil

    return try await withCheckedThrowingContinuation { done in
      DispatchQueue.global(qos: .userInitiated).async {
        done.resume(
          with: Result {
            try autoreleasepool { try look(file, small) }
          })
      }
    }
  }

  /// On white and the right way up, so that everything sees one picture. Nil when
  /// damaged.
  static func picture(file: Data?, small: UIImage?, side: Int) -> CGImage? {
    let source = file.flatMap { CGImageSourceCreateWithData($0 as CFData, nil) }
    guard let opened = source.flatMap({ decode($0, side: side) }) ?? small?.cgImage else {
      return nil
    }
    return draw(opened, turned: source == nil ? small : nil, side: side)?.picture
  }

  /// When one fails, the image counts as not looked at. "No face found" must
  /// never stand for "nobody looked".
  static func perform(
    _ requests: [VNImageBasedRequest], on image: CGImage, onProcessor: Bool
  ) throws {
    #if targetEnvironment(simulator)
      // The simulator has no chip for this.
      requests.forEach(useProcessor)
    #else
      if onProcessor { requests.forEach(useProcessor) }
    #endif
    try VNImageRequestHandler(cgImage: image).perform(requests)
  }

  private static func look(
    file: Data?, small: UIImage?, isFavourite: Bool, side: Int, previewSide: Int,
    onProcessor: Bool
  ) throws -> PhotoReading? {
    let source = file.flatMap { CGImageSourceCreateWithData($0 as CFData, nil) }
    guard let image = picture(file: file, small: small, side: side),
      let preview = draw(image, turned: nil, side: previewSide)
    else { return nil }

    let faces = VNDetectFaceRectanglesRequest()
    let areas = VNDetectTextRectanglesRequest()
    let labels = VNClassifyImageRequest()
    let words = VNRecognizeTextRequest()
    words.recognitionLevel = .accurate
    words.usesLanguageCorrection = true
    words.recognitionLanguages = try languages(of: words)
    try perform([faces, areas, labels, words], on: image, onProcessor: onProcessor)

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
      hindiLines: hindi(image, onProcessor: onProcessor),
      labels: (labels.results ?? []).filter { $0.confidence >= 0.1 }.map {
        ImageLabel(name: $0.identifier, confidence: Double($0.confidence))
      },
      previewWidth: Int64(preview.picture.width),
      previewHeight: Int64(preview.picture.height),
      previewRgba: FlutterStandardTypedData(bytes: preview.rgba)
    )
  }

  /// English, and Hindi on the day Apple adds it.
  static func languages(of request: VNRecognizeTextRequest) throws -> [String] {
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
  static func hindi(_ picture: CGImage, onProcessor: Bool) -> [ReadLine]? {
    do {
      return try HindiReader.read(picture, onProcessor: onProcessor).map { line in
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
  static func box(_ found: CGRect) -> FoundBox {
    FoundBox(
      left: found.minX, top: 1 - found.maxY, right: found.maxX, bottom: 1 - found.minY)
  }
}
