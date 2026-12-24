import ExpoModulesCore

public final class ComposerTrayModule: Module {
  public func definition() -> ModuleDefinition {
    Name("ComposerTray")

    // `-ComposerTrayDisabled YES` turns the tray off, so one build can be
    // measured with and without it.
    Constant("isEnabled") {
      guard #available(iOS 17, *) else { return false }
      return !UserDefaults.standard.bool(forKey: "ComposerTrayDisabled")
    }

    AsyncFunction("attachFiles") { (paths: [String], serverUrl: String) in
      let page = try await ComposerPage.waitForComposer(serverURL: URL(string: serverUrl))
      for path in paths {
        let url = path.hasPrefix("file:") ? URL(string: path)! : URL(fileURLWithPath: path)
        let file = try await Task.detached { try ImageFile.read(url, name: nil) }.value
        try await page.attach(file)
      }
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
