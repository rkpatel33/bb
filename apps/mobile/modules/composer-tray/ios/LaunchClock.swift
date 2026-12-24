import Foundation
import OSLog

/// Logs how long after the process started each launch step happened.
enum LaunchClock {
  private static let log = Logger(subsystem: "app.getbb.mobile", category: "launch")

  static func mark(_ event: String) {
    var info = kinfo_proc()
    var size = MemoryLayout<kinfo_proc>.stride
    var query = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    guard sysctl(&query, 4, &info, &size, nil, 0) == 0 else { return }
    let start = info.kp_proc.p_starttime
    let started = Double(start.tv_sec) + Double(start.tv_usec) / 1_000_000
    let ms = Int((Date().timeIntervalSince1970 - started) * 1000)
    log.notice("launch \(event, privacy: .public)_ms=\(ms)")
  }
}
