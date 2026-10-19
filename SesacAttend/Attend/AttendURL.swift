import Foundation

/// 새싹 출석 페이지 주소. QR 문자열을 화이트리스트로 검증한 뒤, 검증된 값으로만 URL을 다시 만든다.
struct AttendURL: Equatable, Identifiable {
    static let host = "sesac.seoul.kr"
    static let path = "/sesac/attendance/attendCertForm.do"

    let crsTocSn: String
    var id: String { crsTocSn }

    var url: URL {
        var comps = URLComponents()
        comps.scheme = "https"
        comps.host = Self.host
        comps.path = Self.path
        comps.queryItems = [URLQueryItem(name: "crsTocSn", value: crsTocSn)]
        return comps.url!
    }

    init(crsTocSn: String) {
        self.crsTocSn = crsTocSn
    }

    init?(qrString: String) {
        let trimmed = qrString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let comps = URLComponents(string: trimmed),
              comps.scheme == "https",
              comps.host?.lowercased() == Self.host,
              comps.port == nil, comps.user == nil, comps.password == nil,
              comps.path == Self.path,
              let sn = comps.queryItems?.first(where: { $0.name == "crsTocSn" })?.value,
              sn.range(of: #"^\d{1,10}$"#, options: .regularExpression) != nil
        else { return nil }
        crsTocSn = sn
    }

    /// 앱 안 웹 화면의 최상위 이동은 새싹 https 페이지로만 허용한다.
    static func allowsMainFrameNavigation(to url: URL) -> Bool {
        url.scheme == "https" && url.host?.lowercased() == host
    }
}
