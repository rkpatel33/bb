import ExpoModulesCore
import OSLog

private let log = Logger(subsystem: "app.getbb.mobile", category: "share")

struct SharedFile: Record {
  @Field var path = ""
  @Field var name: String?

  var url: URL {
    path.hasPrefix("file:") ? URL(string: path) ?? URL(fileURLWithPath: path) : URL(fileURLWithPath: path)
  }

  /// The share extension leaves its own copy in the app group folder.
  func deleteCopy() {
    guard url.path.contains("/Shared/AppGroup/") else { return }
    try? FileManager.default.removeItem(at: url)
  }
}

public final class ComposerTrayModule: Module {
  public func definition() -> ModuleDefinition {
    Name("ComposerTray")

    // `-ComposerTrayDisabled YES` turns the tray off, so one build can be
    // measured with and without it.
    Constant("isEnabled") {
      guard #available(iOS 17, *) else { return false }
      return !UserDefaults.standard.bool(forKey: "ComposerTrayDisabled")
    }

    AsyncFunction("attachFiles") { (files: [SharedFile], serverUrl: String) in
      log.notice("shared files=\(files.count)")
      let page = try await ComposerPage.waitForComposer(serverURL: URL(string: serverUrl))
      var failure: Error?
      for shared in files {
        // One bad file must not stop the others.
        do {
          let file = try await Task.detached { try ImageFile.read(shared.url, name: shared.name) }.value
          let name = try await page.attach(file)
          log.notice("shared attached bytes=\(file.data.count) shown_as=\(name.isEmpty ? "count" : "preview", privacy: .public)")
        } catch {
          log.error("shared file failed: \(error.localizedDescription, privacy: .public)")
          failure = error
        }
        shared.deleteCopy()
      }
      if let failure { throw failure }
    }

    Function("markLaunch") { (event: String) in LaunchClock.mark(event) }

    Function("pagePicture") { (key: String) in PagePicture.url(key: key)?.absoluteString }
    AsyncFunction("savePagePicture") { @MainActor (key: String) async in PagePicture.save(key: key) }
    Function("clearPagePictures") { PagePicture.clear() }

    View(ComposerTrayView.self) {
      Events("onMore", "onFailure")
      Prop("serverUrl") { (view, url: String) in view.serverURL = URL(string: url) }
      Prop("isOpen") { (view, isOpen: Bool) in view.isOpen = isOpen }
      Prop("bottomInset") { (view, inset: Double) in view.bottomInset = inset }
    }
  }
}
