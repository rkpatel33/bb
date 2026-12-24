import XCTest

/// Same photo, same app, same method: the only difference is `trayDisabled`.
class AttachBench: ShellTestCase {
  var iterations: Int { Int(ProcessInfo.processInfo.environment["ITERATIONS"] ?? "") ?? 10 }
  var photos: XCUIElementQuery {
    app.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo,' OR label BEGINSWITH 'Screenshot,'"))
  }

  func clearAttachments() {
    while removeButtons.firstMatch.exists { tap(removeButtons.firstMatch); usleep(200_000) }
  }

  func waitForAttachments(_ count: Int) {
    let deadline = Date().addingTimeInterval(15)
    while removeButtons.count < count {
      if Date() > deadline { screenshot("failed"); return XCTFail("not attached\n\(app.debugDescription)") }
    }
  }

  func measure(_ name: String, count: Int, pick: () -> Void) {
    clearAttachments()
    for i in 0...iterations {
      resetTaps()
      let start = DispatchTime.now().uptimeNanoseconds
      pick()
      let lastTap = DispatchTime.now().uptimeNanoseconds
      waitForAttachments(count)
      let end = DispatchTime.now().uptimeNanoseconds
      // The first pass warms the picker process and is not counted.
      if i > 0 {
        metric(name, "\(taps),\((end - start) / 1_000_000),\((end - lastTap) / 1_000_000)")
      }
      if app.buttons["composer-tray-more"].isHittable { web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap() }
      clearAttachments()
    }
  }
}

final class AttachBeforeTests: AttachBench {
  override var trayDisabled: Bool { true }

  private func pick(_ count: Int) {
    tap(plus)
    tap(page("Attach files"))
    let library = app.buttons["Photo Library"].firstMatch
    // The keyboard can hide this menu again, so tap until the picker is up.
    for _ in 0..<8 {
      guard library.waitForExistence(timeout: 2) else { continue }
      if taps > 2 { usleep(.random(in: 0..<2_500_000)) }
      library.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
      countTap()
      if photos.firstMatch.waitForExistence(timeout: 2) { break }
    }
    for i in 1...count { tap(photos.element(boundBy: i)) }
    tap(app.buttons["Add"].firstMatch)
  }
  func testOne() { measure("before-one", count: 1) { pick(1) } }
  func testThree() { measure("before-three", count: 3) { pick(3) } }
}

final class AttachAfterTests: AttachBench {
  private func pick(_ count: Int) {
    tap(plus)
    for i in 1...count { tap(photos.element(boundBy: i)) }
  }
  func testOne() { measure("after-one", count: 1) { pick(1) } }
  func testThree() { measure("after-three", count: 3) { pick(3) } }
}
