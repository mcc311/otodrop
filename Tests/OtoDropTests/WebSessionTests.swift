import XCTest
@testable import OtoDrop

final class WebSessionTests: XCTestCase {
    func testKeepsNothingOnDisk() throws {
        let settings = WebSession.shared.configuration
        XCTAssertNil(settings.httpCookieStorage)
        XCTAssertEqual(settings.urlCache?.diskCapacity ?? 0, 0)
    }

    /// The stored covers are not tested here: URLCache still answers from memory after its files are emptied
    func testRemovesCookiesStoredByEarlierVersions() throws {
        let storage = HTTPCookieStorage.shared
        storage.setCookie(try XCTUnwrap(HTTPCookie(properties: [.name: "_octo", .value: "1", .domain: "github.com", .path: "/", .expires: Date.distantFuture])))
        WebSession.removeStoredData()
        XCTAssertEqual(storage.cookies ?? [], [])
    }
}
