import BackgroundTasks
import UIKit
import Vision

let id = "app.shuddhify.probe.search"
func say(_ text: String) { NSLog("PROBE %@", text) }

func readOnce() -> String {
  let size = CGSize(width: 800, height: 600)
  let image = UIGraphicsImageRenderer(size: size).image { context in
    UIColor.white.setFill()
    context.fill(CGRect(origin: .zero, size: size))
    ("Good Morning" as NSString).draw(
      at: CGPoint(x: 60, y: 200), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 80)])
  }
  let start = Date()
  let words = VNRecognizeTextRequest()
  let faces = VNDetectFaceRectanglesRequest()
  do {
    try VNImageRequestHandler(cgImage: image.cgImage!).perform([words, faces])
  } catch { return "Vision failed: \(error)" }
  let text = words.results?.first?.topCandidates(1).first?.string ?? "nothing"
  return "Vision read '\(text)' in \(Int(Date().timeIntervalSince(start) * 1000)) ms"
}

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
  var window: UIWindow?
  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    window = UIWindow(frame: UIScreen.main.bounds)
    window?.rootViewController = UIViewController()
    window?.makeKeyAndVisible()
    say("system \(UIDevice.current.systemVersion), in front: \(readOnce())")
    say("graphics chip allowed: \(BGTaskScheduler.supportedResources.contains(.gpu))")
    let known = BGTaskScheduler.shared.register(forTaskWithIdentifier: id, using: .global()) { task in
      guard let task = task as? BGContinuedProcessingTask else { return say("another kind of task") }
      say("the task has started")
      task.expirationHandler = { say("the task has expired") }
      task.progress.totalUnitCount = 40
      for step in 1...40 {
        let result = readOnce()
        task.progress.completedUnitCount = Int64(step)
        DispatchQueue.main.async {
          say("step \(step), state \(UIApplication.shared.applicationState.rawValue): \(result)")
        }
        Thread.sleep(forTimeInterval: 1)
      }
      task.setTaskCompleted(success: true)
      say("the task is done")
    }
    say("registered: \(known)")
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
      let request = BGContinuedProcessingTaskRequest(
        identifier: id, title: "Looking for forwards", subtitle: "Starting")
      request.strategy = .fail
      do {
        try BGTaskScheduler.shared.submit(request)
        say("submitted")
      } catch { say("not accepted: \(error)") }
    }
    return true
  }
}
