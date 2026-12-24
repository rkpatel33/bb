import os
import UIKit
import WebKit

/// The last painted frame of a page, shown at the next launch while it loads.
enum PagePicture {
  private static let folder = FileManager.default
    .urls(for: .cachesDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("page-pictures", isDirectory: true)

  private static func file(_ key: String) -> URL {
    let name = Data(key.utf8).base64EncodedString()
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "=", with: "")
    return folder.appendingPathComponent(name).appendingPathExtension("jpg")
  }

  static func url(key: String) -> URL? {
    let url = file(key)
    return FileManager.default.fileExists(atPath: url.path) ? url : nil
  }

  /// Goes up on every clear, so a snapshot that was already running is not written after it.
  private static let clears = OSAllocatedUnfairLock(initialState: 0)

  @MainActor
  static func save(key: String) {
    let clearsBefore = clears.withLock { $0 }
    guard
      let window = UIApplication.shared.connectedScenes
        .compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first,
      let webView = ComposerPage.findWebView(in: window)
    else { return }
    // With the keyboard or tray open the page is shorter and would not fit at launch.
    guard webView.bounds.height >= window.bounds.height - 1 else { return clear() }
    let task = UIApplication.shared.beginBackgroundTask()
    webView.takeSnapshot(with: nil) { image, _ in
      if clears.withLock({ $0 }) == clearsBefore, let data = image?.jpegData(compressionQuality: 0.8) {
        // One picture is enough: only the last page is restored.
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: file(key), options: [.atomic, .completeFileProtection])
      }
      UIApplication.shared.endBackgroundTask(task)
    }
  }

  static func clear() {
    clears.withLock { $0 += 1 }
    try? FileManager.default.removeItem(at: folder)
  }
}
