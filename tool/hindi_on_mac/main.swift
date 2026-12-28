import CoreGraphics
import Foundation
import ImageIO
import Vision

// Reads images the way the iPhone engine does, on a Mac and without a
// simulator. One line of JSON for each image. See `tool/hindi_on_mac.sh`.

func box(_ found: CGRect) -> [Double] {
  [found.minX, 1 - found.maxY, found.maxX, 1 - found.minY].map { Double($0) }
}

var images = 0
var seconds = 0.0

func hindi(_ picture: CGImage) throws -> [[Any]] {
  let start = Date()
  let lines = try reader.read(picture)
  seconds += Date().timeIntervalSince(start)
  images += 1
  let width = Double(picture.width)
  let height = Double(picture.height)
  return lines.map { line in
    let box = [
      line.box.minX / width, line.box.minY / height, line.box.maxX / width, line.box.maxY / height,
    ]
    return [line.text, line.confidence] + box.map { Double($0) }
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
    "areas": areaBoxes,
    "lines": lines.map { [$0.text.string, Double($0.text.confidence)] + $0.box as [Any] },
    "hindi": try hindi(picture),
  ]
}

let folder = CommandLine.arguments[1]
FileManager.default.createFile(atPath: CommandLine.arguments[2], contents: nil)
// Not to the console, where the system prints as well.
let out = FileHandle(forWritingAtPath: CommandLine.arguments[2])!
let reader = HindiReader(on: CommandLine.arguments[3] == "cpu" ? .cpuOnly : .all)
while let path = readLine() {
  try autoreleasepool {
    guard var found = try look(folder + "/" + path) else { throw CocoaError(.fileReadCorruptFile) }
    found["path"] = path
    out.write(try JSONSerialization.data(withJSONObject: found) + Data("\n".utf8))
  }
}
/// What the phone counts against an app, in MB.
func memory() -> Int {
  var facts = task_vm_info_data_t()
  var size = mach_msg_type_number_t(
    MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
  let answer = withUnsafeMutablePointer(to: &facts) { facts in
    facts.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
      task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &size)
    }
  }
  return answer == KERN_SUCCESS ? Int(facts.phys_footprint / 1_000_000) : -1
}
let before = memory()
reader.letGo()
Thread.sleep(forTimeInterval: 5)
FileHandle.standardError.write(
  Data("Memory: \(before) MB with the Hindi models, \(memory()) MB without them\n".utf8))
let note = "\(images) images, \(Int(seconds * 1000) / max(1, images)) ms of Hindi each\n"
FileHandle.standardError.write(Data(note.utf8))
