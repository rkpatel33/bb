import WebKit

/// The composer inside the shell's web view.
@MainActor
struct ComposerPage {
  let webView: WKWebView

  /// Files go only to the paired server's own page.
  init?(in window: UIWindow?, serverURL: URL?) {
    guard let window, let webView = Self.findWebView(in: window),
      let page = webView.url, let serverURL,
      page.scheme == serverURL.scheme, page.host == serverURL.host, page.port == serverURL.port
    else { return nil }
    self.webView = webView
  }

  /// A shared file can arrive before the page has loaded.
  static func waitForComposer(serverURL: URL?) async throws -> ComposerPage {
    for _ in 0..<150 {
      let window = UIApplication.shared.connectedScenes
        .compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
      if let page = ComposerPage(in: window, serverURL: serverURL),
        let ready = try? await page.webView.callAsyncJavaScript(
          "return window.bb?.composerTray?.isReady() === true", contentWorld: .page),
        ready as? Bool == true
      { return page }
      try await Task.sleep(for: .milliseconds(200))
    }
    throw ComposerPageError.noPage
  }

  /// Resolves once the attachment's preview is painted. Returns the name the
  /// page gave it, which differs from the file's when a draft has the same one.
  @discardableResult
  func attach(_ file: ImageFile) async throws -> String {
    let result = try await webView.callAsyncJavaScript(
      "return await window.bb.composerTray.attach(name, type, data)",
      arguments: ["name": file.name, "type": file.type, "data": file.data.base64EncodedString()],
      contentWorld: .page
    )
    guard let name = result as? String else { throw ComposerPageError.notAttached }
    return name
  }

  func remove(_ name: String) async {
    _ = try? await webView.callAsyncJavaScript(
      "window.bb.composerTray.remove(name)", arguments: ["name": name], contentWorld: .page)
  }

  static func findWebView(in view: UIView) -> WKWebView? {
    if let webView = view as? WKWebView { return webView }
    for subview in view.subviews {
      if let found = findWebView(in: subview) { return found }
    }
    return nil
  }
}

enum ComposerPageError: LocalizedError {
  case notAttached, noPage
  var errorDescription: String? {
    switch self {
    case .notAttached: "The composer did not accept the file."
    case .noPage: "The composer is not on screen."
    }
  }
}
