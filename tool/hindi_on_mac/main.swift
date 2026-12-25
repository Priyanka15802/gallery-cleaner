import CoreGraphics
import Foundation
import ImageIO
import Vision

// Reads images the way the iPhone engine does, on a Mac and without a
// simulator. One line of JSON for each image. See `tool/hindi_on_mac.sh`.

func box(_ found: CGRect) -> [Double] {
  [found.minX, 1 - found.maxY, found.maxX, 1 - found.minY].map { Double($0) }
}

var lineCount = 0
var seconds = 0.0

func hindi(_ picture: CGImage, _ boxes: [[Double]]) throws -> [[Any]] {
  let width = Double(picture.width)
  let height = Double(picture.height)
  return try boxes.map { b in
    let start = Date()
    let (text, confidence) = try reader.read(
      picture,
      CGRect(
        x: b[0] * width, y: b[1] * height, width: (b[2] - b[0]) * width,
        height: (b[3] - b[1]) * height))
    seconds += Date().timeIntervalSince(start)
    lineCount += 1
    return [text, confidence] + b
  }
}

func look(_ path: String) throws -> [String: Any]? {
  guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
    let picture = CGImageSourceCreateThumbnailAtIndex(
      source, 0,
      [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: 1600,
      ] as CFDictionary)
  else { return nil }
  let areas = VNDetectTextRectanglesRequest()
  let words = VNRecognizeTextRequest()
  words.recognitionLevel = .accurate
  words.usesLanguageCorrection = true
  words.recognitionLanguages = ["en-US"]
  try VNImageRequestHandler(cgImage: picture).perform([areas, words])
  let areaBoxes = (areas.results ?? []).map { box($0.boundingBox) }
  let lines = (words.results ?? []).compactMap { line in
    line.topCandidates(1).first.map { (text: $0, box: box(line.boundingBox)) }
  }
  return [
    "size": [picture.width, picture.height],
    "areas": try hindi(picture, areaBoxes),
    "lines": lines.map { [$0.text.string, Double($0.text.confidence)] + $0.box as [Any] },
    "hindi": try hindi(picture, lines.map(\.box)),
  ]
}

let folder = CommandLine.arguments[1]
FileManager.default.createFile(atPath: CommandLine.arguments[2], contents: nil)
// Not to the console, where the system prints as well.
let out = FileHandle(forWritingAtPath: CommandLine.arguments[2])!
let reader = HindiReader(on: ["cpu": .cpuOnly, "gpu": .cpuAndGPU][CommandLine.arguments[3]] ?? .all)
while let path = readLine() {
  try autoreleasepool {
    guard var found = try look(folder + "/" + path) else { throw CocoaError(.fileReadCorruptFile) }
    found["path"] = path
    out.write(try JSONSerialization.data(withJSONObject: found) + Data("\n".utf8))
  }
}
let note = "\(lineCount) lines, \(Int(seconds * 1000) / max(1, lineCount)) ms each\n"
FileHandle.standardError.write(Data(note.utf8))
