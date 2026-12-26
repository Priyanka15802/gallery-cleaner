import UIKit

/// Says how warm the phone is and how full its battery.
final class Condition: ConditionApi {
  func condition() throws -> ConditionFacts {
    MainActor.assumeIsolated {
      let device = UIDevice.current
      // Without this the iPhone does not say.
      device.isBatteryMonitoringEnabled = true
      let level = device.batteryLevel
      return ConditionFacts(
        heat: Int64(ProcessInfo.processInfo.thermalState.rawValue),
        batteryPercent: level < 0 ? nil : Int64((level * 100).rounded()),
        isPluggedIn: device.batteryState == .charging || device.batteryState == .full)
    }
  }
}
