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

  @MainActor
  static func save(key: String) {
    guard
      let window = UIApplication.shared.connectedScenes
        .compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first,
      let webView = ComposerPage.findWebView(in: window)
    else { return }
    let task = UIApplication.shared.beginBackgroundTask()
    webView.takeSnapshot(with: nil) { image, _ in
      if let data = image?.jpegData(compressionQuality: 0.8) {
        // One picture is enough: only the last page is restored.
        clear()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: file(key), options: [.atomic, .completeFileProtection])
      }
      UIApplication.shared.endBackgroundTask(task)
    }
  }

  static func clear() {
    try? FileManager.default.removeItem(at: folder)
  }
}
