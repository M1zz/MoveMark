import XCTest
@testable import MoveMark

final class SharedInboxTests: XCTestCase {
    func testSharedImageIsTakenExactlyOnce() {
        _ = SharedInbox.take()
        let data = Data([1, 2, 3])
        XCTAssertTrue(SharedInbox.store(data))
        XCTAssertEqual(SharedInbox.take(), data)
        XCTAssertNil(SharedInbox.take())
    }
}
