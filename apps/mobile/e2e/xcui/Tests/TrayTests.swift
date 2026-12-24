import XCTest

final class TrayTests: ShellTestCase {
  private var tray: XCUIElement { app.otherElements["composer-tray"].firstMatch }
  private var photos: XCUIElementQuery {
    app.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo' OR label BEGINSWITH 'Screenshot'"))
  }

  private func wait(_ message: String, timeout: TimeInterval = 10, _ condition: () -> Bool) {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline { if condition() { return }; usleep(50_000) }
    screenshot("failed")
    XCTFail(message)
  }

  private func openTray() {
    tap(plus)
    wait("tray did not open") { photos.firstMatch.exists }
    acknowledgePrivacyNotice()
  }

  /// iOS shows this once per install, on top of the first strip.
  private func acknowledgePrivacyNotice() {
    if app.textViews["Private Access to Photos"].waitForExistence(timeout: 1) {
      app.buttons["OK"].firstMatch.tap()
    }
  }

  func testAPhotoTakesTwoTaps() {
    let before = removeButtons.count
    resetTaps()
    openTray()
    tap(photos.firstMatch)
    wait("photo was not attached") { removeButtons.count == before + 1 }
    XCTAssertEqual(taps, 2)
    usleep(300_000)
    screenshot("attached")
  }

  func testTappingAPhotoAgainRemovesIt() {
    let before = removeButtons.count
    openTray()
    tap(photos.element(boundBy: 0))
    tap(photos.element(boundBy: 1))
    wait("photos were not attached") { removeButtons.count == before + 2 }
    let names = removeButtons.allElementsBoundByIndex.map(\.label)
    tap(photos.element(boundBy: 0))
    wait("photo was not removed") { removeButtons.count == before + 1 }
    let left = removeButtons.allElementsBoundByIndex.map(\.label)
    XCTAssertEqual(Array(left.prefix(before)), Array(names.prefix(before)), "an older attachment was removed")
  }

  func testTrayReplacesKeyboardWithoutMovingThePage() {
    tap(editor)
    XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
    sleep(1)
    let before = plus.frame
    tap(plus)
    var positions = Set<CGFloat>()
    for _ in 0..<12 { positions.insert(plus.frame.minY) }
    XCTAssertEqual(positions, [before.minY])
    wait("keyboard stayed up") { !app.keyboards.firstMatch.exists }
    screenshot("tray-replaced-keyboard")
    tap(editor)
    wait("keyboard did not return") { app.keyboards.firstMatch.exists }
    sleep(1)
    XCTAssertEqual(plus.frame.minY, before.minY)
  }

  func testMoreOpensTheWebMenu() {
    openTray()
    tap(app.buttons["composer-tray-more"])
    XCTAssertTrue(page("Attach files").waitForExistence(timeout: 5), app.debugDescription)
  }

  /// WebKit's own file menu fights with the keyboard in this app, so it must never open.
  func testAttachFilesInTheWebMenuOpensTheTray() {
    openTray()
    tap(app.buttons["composer-tray-more"])
    tap(page("Attach files"))
    wait("tray did not open") { app.buttons["composer-tray-more"].isHittable }
    for _ in 0..<20 {
      XCTAssertFalse(app.buttons["Photo Library"].exists)
      XCTAssertFalse(app.keyboards.firstMatch.exists)
    }
  }

  func testTappingThePageClosesTheTray() {
    openTray()
    let open = plus.frame.minY
    web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
    wait("tray stayed open") { plus.frame.minY > open + 100 }
  }

  func testFilesAndPhotosOpenSystemPickers() {
    openTray()
    tap(app.buttons["composer-tray-files"])
    let cancel = app.buttons["Cancel"].firstMatch
    XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10))
    screenshot("files")
    if cancel.exists { cancel.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
  }
}
