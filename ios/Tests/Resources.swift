import XCTest
final class Resources: XCTestCase {
    func testBundle() throws {
        let root = try XCTUnwrap(Bundle.main.resourceURL).appendingPathComponent("Web")
        for name in ["index.html","app.js","style.css","fonts/brush.woff"] +
          (1...4).flatMap({ ["music/\($0).mp3.js","art/\($0).webp","art/\($0)p.webp"] }) {
            let data = try Data(contentsOf:root.appendingPathComponent(name))
            XCTAssertGreaterThan(data.count,100)
        }
    }
}
