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
    let before = removeButtons.count
    tap(photos.element(boundBy: 1))
    let deadline = Date().addingTimeInterval(10)
    while removeButtons.count == before, Date() < deadline {}
    screenshot("thread-composer")
    let send = web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Send' OR label BEGINSWITH 'Submit' OR label BEGINSWITH 'Queue'")).firstMatch
    tap(send)
    sleep(2)
    screenshot("thread-sent")
    XCTAssertFalse(app.buttons["composer-tray-more"].isHittable, "the tray stayed open after sending")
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
    let title = web.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Idle thread'")).firstMatch
    XCTAssertTrue(title.waitForExistence(timeout: 10), app.debugDescription)
    XCTAssertFalse(page("Recent").exists)
    screenshot("cold-launch-done")
  }

  func testSharingAPhotoFromPhotos() {
    let library = XCUIApplication(bundleIdentifier: "com.apple.mobileslideshow")
    library.launch()
    let alerts = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    if library.buttons["Continue"].waitForExistence(timeout: 2) { library.buttons["Continue"].tap() }
    if alerts.buttons["Don’t Allow"].waitForExistence(timeout: 4) { alerts.buttons["Don’t Allow"].tap() }
    let photo = library.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo,'")).firstMatch
    XCTAssertTrue(photo.waitForExistence(timeout: 10), library.debugDescription)
    photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    let share = library.buttons["Share"].firstMatch
    XCTAssertTrue(share.waitForExistence(timeout: 5), library.debugDescription)
    share.tap()
    sleep(3)
    screenshot("share-sheet")
    let target = library.descendants(matching: .any).matching(NSPredicate(format: "label == 'bb shell'")).firstMatch
    XCTAssertTrue(target.waitForExistence(timeout: 10), library.debugDescription)
    target.tap()
    XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    XCTAssertTrue(removeButtons.firstMatch.waitForExistence(timeout: 15), app.debugDescription)
    sleep(1)
    screenshot("shared")
  }
}
