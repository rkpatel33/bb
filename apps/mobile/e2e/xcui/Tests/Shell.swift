import XCTest

/// Drives the installed shell app with real taps against the mobile e2e backend.
class ShellTestCase: XCTestCase {
  let app = XCUIApplication(bundleIdentifier: "app.getbb.mobile.shell")
  private(set) var taps = 0

  var trayDisabled: Bool { false }

  override func setUpWithError() throws {
    continueAfterFailure = false
    app.launchArguments = ["-ComposerTrayDisabled", trayDisabled ? "YES" : "NO"]
    app.launch()
    pairIfNeeded()
  }

  var web: XCUIElement { app.webViews.firstMatch }
  /// WebKit reports many buttons as `other`, so match on the label alone.
  func page(_ label: String) -> XCUIElement {
    web.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
  }
  var plus: XCUIElement { page("Prompt actions") }
  var editor: XCUIElement { web.textViews.firstMatch }
  var removeButtons: XCUIElementQuery {
    web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Remove '"))
  }

  func pairIfNeeded() {
    let address = app.textFields["server-url-input"]
    let notNow = app.buttons["Not now"].firstMatch
    let deadline = Date().addingTimeInterval(30)
    while Date() < deadline, !address.exists {
      if notNow.exists { notNow.tap() }
      if plus.exists { return }
      usleep(100_000)
    }
    address.tap()
    address.typeText("http://127.0.0.1:41999")
    app.staticTexts["Server URL"].firstMatch.tap()
    app.buttons["add-server-submit"].tap()
    let code = app.textFields["server-code-input"]
    XCTAssertTrue(code.waitForExistence(timeout: 20))
    code.tap()
    code.typeText(ProcessInfo.processInfo.environment["PAIRING_CODE"] ?? "")
    app.staticTexts["Sign-in code"].firstMatch.tap()
    app.buttons["add-server-submit"].tap()
    if notNow.waitForExistence(timeout: 3) { notNow.tap() }
    XCTAssertTrue(plus.waitForExistence(timeout: 30), app.debugDescription)
  }

  /// Taps a visible point, the way a finger does, and counts it.
  func tap(_ element: XCUIElement, timeout: TimeInterval = 10) {
    XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(element) is missing\n\(app.debugDescription)")
    element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    taps += 1
  }

  func resetTaps() { taps = 0 }

  func screenshot(_ name: String) {
    let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    shot.name = name
    shot.lifetime = .keepAlways
    add(shot)
  }

  func metric(_ name: String, _ value: Any) { print("METRIC \(name)=\(value)") }
}
