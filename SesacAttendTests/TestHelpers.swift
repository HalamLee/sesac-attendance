import Foundation
@testable import SesacAttend

/// 서울 시각으로 Date를 만든다.
func seoul(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
    var comps = DateComponents()
    comps.year = y; comps.month = m; comps.day = d; comps.hour = h; comps.minute = min
    return SeoulClock.calendar.date(from: comps)!
}
