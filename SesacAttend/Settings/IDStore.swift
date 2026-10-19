import Foundation

/// 새싹 회원ID를 이 기기에만 저장한다. (비밀번호는 다루지 않음)
struct IDStore {
    private static let key = "memberID"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var memberID: String? { defaults.string(forKey: Self.key) }

    /// 앞뒤 공백을 지우고 저장. 빈 값이나 중간 공백이 있으면 저장하지 않는다.
    @discardableResult
    func save(_ raw: String) -> Bool {
        guard let id = Self.normalize(raw) else { return false }
        defaults.set(id, forKey: Self.key)
        return true
    }

    func delete() { defaults.removeObject(forKey: Self.key) }

    static func normalize(_ raw: String) -> String? {
        let id = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty, id.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return nil }
        return id
    }
}
