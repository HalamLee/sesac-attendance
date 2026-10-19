import Foundation

/// 여러 프레임의 판독 결과로 출석코드를 확정한다.
/// 최근 `capacity`개 중 같은 값이 `minCount`회 이상이고 `minRatio` 이상일 때만 확정.
struct CodeVoter {
    var capacity = 7
    var minCount = 3
    var minRatio = 0.6

    private(set) var readings: [String] = []

    @discardableResult
    mutating func add(_ code: String) -> String? {
        readings.append(code)
        if readings.count > capacity { readings.removeFirst(readings.count - capacity) }
        return confirmed
    }

    var confirmed: String? {
        guard let top = counts.first else { return nil }
        let ratio = Double(top.count) / Double(readings.count)
        return top.count >= minCount && ratio >= minRatio ? top.code : nil
    }

    /// 많이 나온 순서의 후보 (같으면 최근에 나온 값 먼저)
    var ranked: [String] { counts.map(\.code) }

    mutating func reset() { readings.removeAll() }

    private var counts: [(code: String, count: Int)] {
        var tally: [String: (count: Int, last: Int)] = [:]
        for (i, c) in readings.enumerated() {
            tally[c, default: (0, i)].count += 1
            tally[c]?.last = i
        }
        return tally
            .sorted { $0.value.count != $1.value.count ? $0.value.count > $1.value.count : $0.value.last > $1.value.last }
            .map { ($0.key, $0.value.count) }
    }
}
