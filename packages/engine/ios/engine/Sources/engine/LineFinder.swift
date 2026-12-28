import CoreGraphics
import CoreML
import Foundation

/// Where a line of writing is, in pixels from the top left. [angle] is how far
/// it runs downhill, in radians.
struct WritingPlace {
  let centre: CGPoint
  let width: Double
  let height: Double
  let angle: Double

  /// The upright box around it.
  var bounds: CGRect {
    let across = width * abs(cos(angle)) + height * abs(sin(angle))
    let down = width * abs(sin(angle)) + height * abs(cos(angle))
    return CGRect(
      x: centre.x - across / 2, y: centre.y - down / 2, width: across, height: down)
  }
}

/// Finds writing in any script. Apple's Vision overlooks many lines in
/// Devanagari. The model comes from PaddleOCR and runs on the phone.
final class LineFinder {
  static let side = 640

  // The limits that PaddleOCR gives for this model.
  private static let isWriting: Float32 = 0.3
  private static let isLine = 0.6
  private static let spread = 1.5

  /// Smaller than this is a speck.
  private static let fewest = 12

  private let model: LocalModel

  init(on units: MLComputeUnits) {
    model = LocalModel("TextFinder", on: units)
  }

  func letGo() { model.letGo() }

  func find(_ picture: CGImage) throws -> [WritingPlace] {
    let side = Self.side
    let scale = Double(side) / Double(max(picture.width, picture.height))
    let size = CGSize(width: Double(picture.width) * scale, height: Double(picture.height) * scale)
    let input = try modelInput(width: side, height: side) { context in
      context.draw(
        picture, in: CGRect(origin: CGPoint(x: 0, y: Double(side) - size.height), size: size))
    }
    let answer = try model.answer(["picture": input])
    guard let map = answer.featureValue(for: "writing")?.multiArrayValue else {
      throw LocalModel.Problem.noAnswer
    }
    return Self.places(in: map.floats(), side: side).map { place in
      WritingPlace(
        centre: CGPoint(x: place.centre.x / scale, y: place.centre.y / scale),
        width: place.width / scale, height: place.height / scale, angle: place.angle)
    }
  }

  /// [map] says for every point how likely it is to be the core of a line.
  /// Neighbouring points belong together.
  private static func places(in map: [Float32], side: Int) -> [WritingPlace] {
    var seen = map.map { !($0 > isWriting) }
    var found: [WritingPlace] = []
    var points: [Int] = []
    for start in map.indices where !seen[start] {
      points.removeAll(keepingCapacity: true)
      points.append(start)
      seen[start] = true
      var next = 0
      var total = 0.0
      while next < points.count {
        let point = points[next]
        next += 1
        total += Double(map[point])
        let (y, x) = point.quotientAndRemainder(dividingBy: side)
        for row in max(0, y - 1)...min(side - 1, y + 1) {
          for column in max(0, x - 1)...min(side - 1, x + 1) {
            let other = row * side + column
            if !seen[other] {
              seen[other] = true
              points.append(other)
            }
          }
        }
      }
      if points.count >= fewest && total / Double(points.count) >= isLine {
        found.append(place(of: points, side: side))
      }
    }
    return found
  }

  /// The narrowest box along the direction in which the points lie.
  private static func place(of points: [Int], side: Int) -> WritingPlace {
    let xs = points.map { Double($0 % side) + 0.5 }
    let ys = points.map { Double($0 / side) + 0.5 }
    let count = Double(points.count)
    let middleX = xs.reduce(0, +) / count
    let middleY = ys.reduce(0, +) / count
    var xx = 0.0
    var yy = 0.0
    var xy = 0.0
    for (x, y) in zip(xs, ys) {
      xx += (x - middleX) * (x - middleX)
      yy += (y - middleY) * (y - middleY)
      xy += (x - middleX) * (y - middleY)
    }
    let across = xs.max()! - xs.min()! + 1
    let down = ys.max()! - ys.min()! + 1
    var angle = atan2(2 * xy, xx - yy) / 2
    // A short word has no clear direction, and nothing here is written upwards.
    if abs(angle) > .pi / 4 || across < down * 1.5 { angle = 0 }

    let along = zip(xs, ys).map { ($0 - middleX) * cos(angle) + ($1 - middleY) * sin(angle) }
    let beside = zip(xs, ys).map { ($1 - middleY) * cos(angle) - ($0 - middleX) * sin(angle) }
    let (left, right) = (along.min()! - 0.5, along.max()! + 0.5)
    let (top, bottom) = (beside.min()! - 0.5, beside.max()! + 0.5)
    let width = right - left
    let height = bottom - top
    let more = width * height * spread / (width + height)
    let x = (left + right) / 2
    let y = (top + bottom) / 2
    return WritingPlace(
      centre: CGPoint(
        x: middleX + x * cos(angle) - y * sin(angle), y: middleY + x * sin(angle) + y * cos(angle)),
      width: width + more, height: height + more, angle: angle)
  }
}
