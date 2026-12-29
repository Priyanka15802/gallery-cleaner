import CoreGraphics
import Photos
import UIKit
import Vision

/// C43: reads the words on an image a second time, in other ways, for the few images
/// that the first reading could not decide. Dart decides which images and what the words
/// then count for (`lib/src/scan/second_reading.dart`). Both ways only change the picture,
/// and Apple's Vision and our Hindi reader read it as in the first reading
/// (`PhotoReader.swift`). On the 1,500 drawn images of C37 the two together found the most
/// without a wrong tick (`docs/input/cards_trial.md`): light and dark turned round, and at
/// each spot only the brightest of red, green and blue.
final class SecondReading: SecondReadingApi {
  private let reader = PhotoReader()

  /// As the first reading (`iphone_images.dart`).
  private static let side = 1600

  /// The darkest and the lightest hundredth become black and white.
  private static let cut = 0.01

  func readAgain(id: String, way: ReadingWay) async throws -> AgainReading? {
    guard let asset = await inBackground({ PHAsset.find(id) }) else { return nil }
    let onProcessor = await Presence.shared.isAway
    return try await reader.open(asset, side: Self.side) { file, small in
      guard let image = PhotoReader.picture(file: file, small: small, side: Self.side),
        let changed = Self.prepared(image, way)
      else { return nil }
      return try Self.read(changed, onProcessor: onProcessor)
    }
  }

  private static func read(_ picture: CGImage, onProcessor: Bool) throws -> AgainReading {
    let areas = VNDetectTextRectanglesRequest()
    let words = VNRecognizeTextRequest()
    words.recognitionLevel = .accurate
    words.usesLanguageCorrection = true
    words.recognitionLanguages = try PhotoReader.languages(of: words)
    try PhotoReader.perform([areas, words], on: picture, onProcessor: onProcessor)
    func line(_ read: ReadLine) -> AgainLine {
      AgainLine(
        text: read.text, confidence: read.confidence, left: read.box.left,
        top: read.box.top, right: read.box.right, bottom: read.box.bottom)
    }
    return AgainReading(
      lines: (words.results ?? []).compactMap { found in
        found.topCandidates(1).first.map {
          line(
            ReadLine(
              text: $0.string, confidence: Double($0.confidence),
              box: PhotoReader.box(found.boundingBox)))
        }
      },
      hindiLines: (PhotoReader.hindi(picture, onProcessor: onProcessor) ?? []).map(line),
      areas: (areas.results ?? []).map {
        let box = PhotoReader.box($0.boundingBox)
        return AgainBox(left: box.left, top: box.top, right: box.right, bottom: box.bottom)
      },
      width: Int64(picture.width),
      height: Int64(picture.height))
  }

  /// [image] changed in [way], as plain sRGB.
  static func prepared(_ image: CGImage, _ way: ReadingWay) -> CGImage? {
    let width = image.width
    let height = image.height
    guard
      let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue),
      let memory = context.data
    else { return nil }
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    let count = width * height
    let pixels = memory.bindMemory(to: UInt8.self, capacity: count * 4)
    if way == .inverted {
      for i in 0..<count {
        pixels[4 * i] = 255 - pixels[4 * i]
        pixels[4 * i + 1] = 255 - pixels[4 * i + 1]
        pixels[4 * i + 2] = 255 - pixels[4 * i + 2]
      }
      return context.makeImage()
    }
    var counts = [Int](repeating: 0, count: 256)
    for i in 0..<count {
      let light = max(pixels[4 * i], pixels[4 * i + 1], pixels[4 * i + 2])
      pixels[4 * i] = light
      counts[Int(light)] += 1
    }
    let cut = Int(Double(count) * Self.cut)
    var low = 0
    var seen = 0
    while low < 255 && seen + counts[low] <= cut {
      seen += counts[low]
      low += 1
    }
    var high = 255
    seen = 0
    while high > 0 && seen + counts[high] <= cut {
      seen += counts[high]
      high -= 1
    }
    let span = max(high - low, 1)
    for i in 0..<count {
      let grey = UInt8(min(max((Int(pixels[4 * i]) - low) * 255 / span, 0), 255))
      pixels[4 * i] = grey
      pixels[4 * i + 1] = grey
      pixels[4 * i + 2] = grey
    }
    return context.makeImage()
  }
}
