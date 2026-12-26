import XCTest

final class Radio: XCTestCase {
    func testRadio() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test"]
        app.launch()
        let ready = app.staticTexts["RadioReady"].firstMatch
        XCTAssertTrue(ready.waitForExistence(timeout:150))
        let point = { (x:Double,y:Double) in
            app.coordinate(withNormalizedOffset:CGVector(dx:x,dy:y))
        }
        point(0.5,0.905).tap()
        XCTAssertTrue(app.staticTexts["RadioPlaying"].firstMatch.waitForExistence(timeout:90))
        point(0.12,0.52).press(forDuration:0.1,thenDragTo:point(0.8,0.52))
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for:.runningBackground,timeout:15) || app.state == .runningBackgroundSuspended)
        app.activate()
        XCTAssertTrue(app.wait(for:.runningForeground,timeout:30))
        app.terminate()
        app.launch()
        XCTAssertTrue(ready.waitForExistence(timeout:150))
        XCTAssertEqual(app.state,.runningForeground)
    }
}
