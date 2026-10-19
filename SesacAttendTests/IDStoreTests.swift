import XCTest
@testable import SesacAttend

final class IDStoreTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() {
        defaults = UserDefaults(suiteName: "IDStoreTests")!
        defaults.removePersistentDomain(forName: "IDStoreTests")
    }

    func test_앞뒤_공백을_지우고_저장() {
        let store = IDStore(defaults: defaults)
        XCTAssertTrue(store.save("  sesac1234 \n"))
        XCTAssertEqual(store.memberID, "sesac1234")
    }

    func test_빈값과_중간_공백은_거부() {
        let store = IDStore(defaults: defaults)
        XCTAssertFalse(store.save("   "))
        XCTAssertFalse(store.save("ses ac"))
        XCTAssertNil(store.memberID)
    }

    func test_삭제() {
        let store = IDStore(defaults: defaults)
        _ = store.save("sesac1234")
        store.delete()
        XCTAssertNil(store.memberID)
    }
}
