import CoreGraphics
import CoreML
import Foundation

/// Reads lines in Devanagari, which Apple's Vision cannot. The model comes from
/// PaddleOCR and runs on the phone. `tool/make_hindi_model.py` makes the file.
final class HindiReader {
  #if targetEnvironment(simulator)
    static let shared = HindiReader(on: .cpuOnly)
  #else
    static let shared = HindiReader(on: .all)
  #endif

  private static let height = 48
  private static let widths = [320, 640, 1280]

  /// One at a time, because two lanes share the model.
  private let turn = NSLock()
  private let units: MLComputeUnits
  private var loaded: (model: MLModel, letters: [Unicode.Scalar])?

  init(on units: MLComputeUnits) {
    self.units = units
  }

  /// The line inside [box], in pixels from the top left. Confidence runs from
  /// 0 to 1, and is 0 when there are no letters.
  func read(_ picture: CGImage, _ box: CGRect) throws -> (text: String, confidence: Double) {
    // A little air around the letters, as in the lines the model learned from.
    let air = box.height * 0.12
    let around = box.insetBy(dx: -air, dy: -air).integral
      .intersection(CGRect(x: 0, y: 0, width: picture.width, height: picture.height))
    guard around.width >= 4, around.height >= 4, let line = picture.cropping(to: around) else {
      return ("", 0)
    }
    let input = try Self.input(line)

    turn.lock()
    defer { turn.unlock() }
    let (model, letters) = try open()
    let answer = try model.prediction(
      from: MLDictionaryFeatureProvider(dictionary: ["line": input]))
    guard let steps = answer.featureValue(for: "letters")?.multiArrayValue,
      let sure = answer.featureValue(for: "confidence")?.multiArrayValue
    else { throw Problem.noAnswer }

    // The model answers for every narrow strip. The same letter in a row is one
    // letter, and 0 stands for none.
    if ProcessInfo.processInfo.environment["HINDI_DEBUG"] != nil {
      let all = (0..<steps.count).map { steps[$0].intValue }
      FileHandle.standardError.write(
        Data("\(input.shape) \(steps.shape) \(steps.strides) \(steps.dataType.rawValue) \(all)\n".utf8))
    }
    var text = String.UnicodeScalarView()
    var total = 0.0
    var last = 0
    for step in 0..<steps.count {
      let letter = steps[step].intValue
      if letter != last && letters.indices.contains(letter - 1) {
        text.append(letters[letter - 1])
        total += sure[step].doubleValue
      }
      last = letter
    }
    return (String(text), text.isEmpty ? 0 : total / Double(text.count))
  }

  private func open() throws -> (model: MLModel, letters: [Unicode.Scalar]) {
    if let loaded { return loaded }
    #if SWIFT_PACKAGE
      let bundle = Bundle.module
    #else
      let own = Bundle(for: HindiReader.self)
      let bundle =
        own.url(forResource: "engine_models", withExtension: "bundle").flatMap(Bundle.init(url:))
        ?? own
    #endif
    guard let file = bundle.url(forResource: "DevanagariLines", withExtension: "mlmodelc") else {
      throw Problem.noModel
    }
    let settings = MLModelConfiguration()
    settings.computeUnits = units
    let model = try MLModel(contentsOf: file, configuration: settings)
    let notes = model.modelDescription.metadata[.creatorDefinedKey] as? [String: String]
    guard let letters = notes?["letters"] else { throw Problem.noModel }
    let ready = (model: model, letters: Array(letters.unicodeScalars))
    loaded = ready
    return ready
  }

  /// The line at the height the model wants, blue first, from -1 to 1. What is
  /// left of the width stays grey.
  private static func input(_ line: CGImage) throws -> MLMultiArray {
    let wanted = (Double(line.width) * Double(height) / Double(line.height)).rounded(.up)
    let width = widths.first { Double($0) >= wanted } ?? widths.last!
    let used = min(width, max(8, Int(wanted)))
    guard
      let context = CGContext(
        data: nil, width: used, height: height, bitsPerComponent: 8, bytesPerRow: used * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else { throw Problem.noMemory }
    context.interpolationQuality = .high
    context.draw(line, in: CGRect(x: 0, y: 0, width: used, height: height))
    guard let memory = context.data else { throw Problem.noMemory }
    let rgba = memory.assumingMemoryBound(to: UInt8.self)

    let input = try MLMultiArray(
      shape: [1, 3, height as NSNumber, width as NSNumber], dataType: .float32)
    let values = input.dataPointer.assumingMemoryBound(to: Float32.self)
    let plane = height * width
    values.update(repeating: 0, count: 3 * plane)
    for y in 0..<height {
      for x in 0..<used {
        let from = (y * used + x) * 4
        for colour in 0..<3 {
          values[colour * plane + y * width + x] = Float32(rgba[from + 2 - colour]) / 127.5 - 1
        }
      }
    }
    return input
  }

  enum Problem: Error { case noModel, noMemory, noAnswer }
}
