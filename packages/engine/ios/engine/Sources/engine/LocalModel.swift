import CoreGraphics
import CoreML
import Foundation

/// A Core ML model that is part of the app. It is opened at the first question, and again
/// at the first one after `letGo`.
final class LocalModel {
  private let name: String
  private let units: MLComputeUnits
  /// One question at a time, because the scan opens two images side by side.
  private let turn = NSLock()
  private var opened: MLModel?

  init(_ name: String, on units: MLComputeUnits) {
    self.name = name
    self.units = units
  }

  func answer(_ question: [String: MLMultiArray]) throws -> MLFeatureProvider {
    turn.lock()
    defer { turn.unlock() }
    return try open().prediction(from: MLDictionaryFeatureProvider(dictionary: question))
  }

  func letGo() {
    turn.lock()
    defer { turn.unlock() }
    opened = nil
  }

  /// What `tool/make_hindi_model.py` wrote into the file.
  func note(_ key: String) throws -> String {
    turn.lock()
    defer { turn.unlock() }
    let notes = try open().modelDescription.metadata[.creatorDefinedKey] as? [String: String]
    guard let note = notes?[key] else { throw Problem.noModel }
    return note
  }

  private func open() throws -> MLModel {
    if let opened { return opened }
    guard let file = Self.bundle.url(forResource: name, withExtension: "mlmodelc") else {
      throw Problem.noModel
    }
    let settings = MLModelConfiguration()
    settings.computeUnits = units
    let model = try MLModel(contentsOf: file, configuration: settings)
    opened = model
    return model
  }

  private static var bundle: Bundle {
    #if SWIFT_PACKAGE
      return .module
    #else
      let own = Bundle(for: LocalModel.self)
      return own.url(forResource: "engine_models", withExtension: "bundle")
        .flatMap(Bundle.init(url:)) ?? own
    #endif
  }

  enum Problem: Error { case noModel, noMemory, noAnswer }
}

/// A picture as our models want it: blue first, from -1 to 1. Whatever [draw]
/// leaves empty is grey.
func modelInput(
  width: Int, height: Int, draw: (CGContext) -> Void
) throws -> MLMultiArray {
  guard
    let context = CGContext(
      data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
  else { throw LocalModel.Problem.noMemory }
  context.setFillColor(CGColor(srgbRed: 0.5, green: 0.5, blue: 0.5, alpha: 1))
  context.fill(CGRect(x: 0, y: 0, width: width, height: height))
  context.interpolationQuality = .high
  draw(context)
  guard let memory = context.data else { throw LocalModel.Problem.noMemory }
  let rgba = memory.assumingMemoryBound(to: UInt8.self)

  let plane = width * height
  let input = try MLMultiArray(
    shape: [1, 3, height as NSNumber, width as NSNumber], dataType: .float32)
  let values = input.dataPointer.assumingMemoryBound(to: Float32.self)
  for point in 0..<plane {
    for colour in 0..<3 {
      values[colour * plane + point] = Float32(rgba[point * 4 + 2 - colour]) / 127.5 - 1
    }
  }
  return input
}

extension MLMultiArray {
  /// All numbers in order. The memory itself may have gaps between the rows.
  func floats() -> [Float32] {
    let plain = MLShapedArray<Float32>(converting: self)
    return plain.scalars
  }
}
