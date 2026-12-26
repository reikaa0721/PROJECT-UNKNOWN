import XCTest
final class Radio: XCTestCase {
    func testRadio() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let web = app.webViews.firstMatch
        XCTAssertTrue(web.waitForExistence(timeout:30))
        func tap(_ label:String) {
            let b = app.buttons[label].firstMatch
            XCTAssertTrue(b.waitForExistence(timeout:15),label)
            b.tap()
        }
        tap("播放")
        tap("暂停")
        tap("下一台")
        tap("上一台")
        tap("电台列表")
        tap("关闭")
        tap("环境混音")
        tap("恢复默认混音")
        tap("关闭")
        let a = web.coordinate(withNormalizedOffset:CGVector(dx:0.12,dy:0.52))
        a.press(forDuration:0.1,thenDragTo:web.coordinate(withNormalizedOffset:CGVector(dx:0.8,dy:0.52)))
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for:.runningBackground,timeout:5) || app.state == .runningBackgroundSuspended)
        app.activate()
        tap("收藏电台")
        app.terminate()
        app.launch()
        tap("取消收藏")
        XCTAssertEqual(app.state,.runningForeground)
    }
}
