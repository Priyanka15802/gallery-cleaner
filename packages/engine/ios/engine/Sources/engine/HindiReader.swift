import CoreGraphics
import CoreML
import Foundation

/// Finds and reads lines in Devanagari, which Apple's Vision cannot. Both models
/// come from PaddleOCR and run on the phone. `tool/make_hindi_model.py` makes
/// the files.
final class HindiReader {
  struct Line {
    /// Empty when there are no letters the model knows.
    let text: String
    /// From 0 to 1.
    let confidence: Double
    /// In pixels from the top left.
    let box: CGRect
  }

  #if targetEnvironment(simulator)
    static let shared = HindiReader(on: .cpuOnly)
  #else
    static let shared = HindiReader(on: .all)
  #endif
  /// For an app that is not on the screen.
  static let onProcessor = HindiReader(on: .cpuOnly)

  /// The phone takes its graphics chip away when the person leaves the app. The words must
  /// not get lost then, so the processor reads whatever the chip could not.
  static func read(_ picture: CGImage, onProcessor: Bool) throws -> [Line] {
    if !onProcessor {
      do {
        return try shared.read(picture)
      } catch {
        NSLog("The Hindi reader goes on without the graphics chip: \(error)")
      }
    }
    return try Self.onProcessor.read(picture)
  }

  /// Gives the memory of the models back. The next picture opens them again. Not on the
  /// caller's thread, because a line that is being read has to end first.
  static func letGo() {
    DispatchQueue.global(qos: .userInitiated).async {
      shared.letGo()
      onProcessor.letGo()
    }
  }

  private static let height = 48
  private static let width = 480

  private let finder: LineFinder
  private let model: LocalModel

  init(on units: MLComputeUnits) {
    finder = LineFinder(on: units)
    model = LocalModel("DevanagariLines", on: units)
  }

  func letGo() {
    finder.letGo()
    model.letGo()
  }

  /// Every place with writing, in no order.
  func read(_ picture: CGImage) throws -> [Line] {
    let whole = CGRect(x: 0, y: 0, width: picture.width, height: picture.height)
    return try finder.find(picture).compactMap { place in
      let box = place.bounds.intersection(whole)
      guard box.width >= 4, box.height >= 4 else { return nil }
      let (text, confidence) = try read(picture, place)
      return Line(text: text, confidence: confidence, box: box)
    }
  }

  private func read(
    _ picture: CGImage, _ place: WritingPlace
  ) throws -> (text: String, confidence: Double) {
    let answer = try model.answer(["line": Self.input(picture, place)])
    guard let steps = answer.featureValue(for: "letters")?.multiArrayValue,
      let sure = answer.featureValue(for: "confidence")?.multiArrayValue
    else { throw LocalModel.Problem.noAnswer }

    // The model answers for every narrow strip. The same letter in a row is one
    // letter, and 0 stands for none.
    let letters = Array(try model.note("letters").unicodeScalars)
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

  /// The line turned level, at the height the model wants. A line that is too
  /// long is squeezed.
  private static func input(_ picture: CGImage, _ place: WritingPlace) throws -> MLMultiArray {
    let wanted = (place.width * Double(height) / place.height).rounded(.up)
    let used = min(Double(width), max(8, wanted))
    // Only the part around the line, so that nothing large is drawn.
    let part = place.bounds.insetBy(dx: -4, dy: -4).integral
      .intersection(CGRect(x: 0, y: 0, width: picture.width, height: picture.height))
    guard let near = picture.cropping(to: part) else { throw LocalModel.Problem.noMemory }
    return try modelInput(width: width, height: height) { context in
      context.clip(to: CGRect(x: 0, y: 0, width: used, height: Double(height)))
      context.translateBy(x: used / 2, y: Double(height) / 2)
      context.scaleBy(x: used / place.width, y: Double(height) / place.height)
      // Core Graphics counts upwards, so the same turn goes the other way.
      context.rotate(by: place.angle)
      context.translateBy(x: -(place.centre.x - part.minX), y: -(part.maxY - place.centre.y))
      context.draw(near, in: CGRect(origin: .zero, size: part.size))
    }
  }
}
