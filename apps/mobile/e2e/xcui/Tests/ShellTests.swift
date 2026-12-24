import XCTest

/// Things around the tray: sending, page restore, and sharing in from Photos.
final class ShellTests: ShellTestCase {
  private var photos: XCUIElementQuery {
    app.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo,' OR label BEGINSWITH 'Screenshot,'"))
  }

  private func openIdleThread() {
    let thread = web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Open Idle thread'")).firstMatch
    if thread.waitForExistence(timeout: 3) { tap(thread) }
  }

  func testSendingFromAThreadWithAPhoto() {
    openIdleThread()
    XCTAssertTrue(editor.waitForExistence(timeout: 10), app.debugDescription)
    tap(editor)
    editor.typeText("look at this")
    tap(plus)
    acknowledgePrivacyNotice()
    let before = removeButtons.count
    tap(photos.element(boundBy: 1))
    let deadline = Date().addingTimeInterval(10)
    while removeButtons.count == before, Date() < deadline {}
    XCTAssertEqual(removeButtons.count, before + 1, "the photo was not attached")
    screenshot("thread-composer")
    let send = web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Send' OR label BEGINSWITH 'Submit' OR label BEGINSWITH 'Queue'")).firstMatch
    tap(send)
    sleep(2)
    screenshot("thread-sent")
    XCTAssertFalse(app.buttons["composer-tray-more"].isHittable, "the tray stayed open after sending")
  }

  func testUntickingAndMoreWorkInAThread() {
    openIdleThread()
    tap(editor)
    tap(plus)
    acknowledgePrivacyNotice()
    let before = removeButtons.count
    tap(photos.element(boundBy: 1))
    var deadline = Date().addingTimeInterval(10)
    while removeButtons.count == before, Date() < deadline {}
    XCTAssertEqual(removeButtons.count, before + 1, "the thumbnail is not visible")
    screenshot("thread-tray")
    XCTAssertFalse(app.keyboards.firstMatch.exists)
    tap(photos.element(boundBy: 1))
    deadline = Date().addingTimeInterval(5)
    while removeButtons.count > before, Date() < deadline {}
    XCTAssertEqual(removeButtons.count, before)
    tap(app.buttons["composer-tray-more"])
    XCTAssertTrue(page("Attach files").waitForExistence(timeout: 5), app.debugDescription)
  }

  func testClosingWhileAPhotoLoadsKeepsIt() {
    tap(plus)
    acknowledgePrivacyNotice()
    let before = removeButtons.count
    tap(photos.element(boundBy: 2))
    web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
    sleep(2)
    if !plus.exists { tap(editor) }
    XCTAssertEqual(removeButtons.count, before + 1)
  }

  func testRotatingWithTheTrayOpen() {
    defer { XCUIDevice.shared.orientation = .portrait }
    tap(editor)
    tap(plus)
    acknowledgePrivacyNotice()
    sleep(1)
    XCUIDevice.shared.orientation = .landscapeLeft
    sleep(2)
    screenshot("landscape")
    XCTAssertFalse(app.buttons["composer-tray-more"].isHittable)
    XCUIDevice.shared.orientation = .portrait
    sleep(2)
    screenshot("portrait-again")
    XCTAssertGreaterThan(web.frame.height, 800)
  }

  func testColdLaunchReturnsToTheThread() {
    openIdleThread()
    sleep(2)
    XCUIDevice.shared.press(.home)
    sleep(2)
    app.terminate()
    app.launch()
    usleep(300_000)
    screenshot("cold-launch-early")
    XCTAssertTrue(editor.waitForExistence(timeout: 10), app.debugDescription)
    XCTAssertFalse(page("Recent").exists)
    screenshot("cold-launch-done")
  }

  func testSharingTwoPhotosWhenNotRunning() { shareTwoPhotos(whileRunning: false) }

  func testSharingTwoPhotosWhileOnAThread() { shareTwoPhotos(whileRunning: true) }

  private func shareTwoPhotos(whileRunning: Bool) {
    openIdleThread()
    tap(editor)
    _ = plus.waitForExistence(timeout: 5)
    while removeButtons.firstMatch.exists { tap(removeButtons.firstMatch); usleep(300_000) }
    XCUIDevice.shared.press(.home)
    sleep(1)
    if !whileRunning { app.terminate() }
    share(count: 2)
    // On the thread, whose resting composer shows a count instead of previews.
    XCTAssertTrue(editor.waitForExistence(timeout: 10))
    XCTAssertFalse(page("Recent").exists)
    sleep(4)
    tap(editor)
    let deadline = Date().addingTimeInterval(10)
    while removeButtons.count < 2, Date() < deadline {}
    screenshot("shared")
    XCTAssertEqual(removeButtons.count, 2)
  }

  private func share(count: Int) {
    let library = XCUIApplication(bundleIdentifier: "com.apple.mobileslideshow")
    library.launch()
    let alerts = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    if library.buttons["Continue"].waitForExistence(timeout: 2) { library.buttons["Continue"].tap() }
    if alerts.buttons["Don’t Allow"].waitForExistence(timeout: 2) { alerts.buttons["Don’t Allow"].tap() }
    library.buttons["Select"].firstMatch.tap()
    let grid = library.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo,'"))
    XCTAssertTrue(grid.firstMatch.waitForExistence(timeout: 10))
    for i in 0..<count { grid.element(boundBy: i).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
    library.buttons["Share"].firstMatch.tap()
    let target = library.descendants(matching: .any).matching(NSPredicate(format: "label == 'bb shell'")).firstMatch
    XCTAssertTrue(target.waitForExistence(timeout: 10), library.debugDescription)
    screenshot("share-sheet")
    target.tap()
    XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
  }
}
