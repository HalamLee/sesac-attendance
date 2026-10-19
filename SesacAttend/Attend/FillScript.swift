import Foundation

/// 출석 페이지 입력칸에 값을 넣는 JS를 만든다.
/// 값 설정과 input/change 이벤트, 테두리 강조까지만 한다. 제출 관련 동작은 절대 넣지 않는다.
enum FillScript {
    /// 이 단어들은 생성된 스크립트에 있으면 안 된다 (테스트로 검사)
    static let forbiddenTokens = ["click", "submit", "fnAtnd", "atndcExec", "focus", "KeyboardEvent", "XMLHttpRequest", "fetch(", "ajax"]

    struct Result: Decodable, Equatable {
        let code: Bool
        let id: Bool
    }

    /// nil인 값은 건드리지 않는다.
    static func make(code: String?, memberID: String?) -> String {
        let payload = ["code": code, "id": memberID]
        let json = (try? JSONEncoder().encode(payload)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return """
        (function () {
          var data = \(json);
          function put(selector, value) {
            var el = document.querySelector(selector);
            if (!el) { return false; }
            if (value === null || value === undefined) { return true; }
            el.value = value;
            el.dispatchEvent(new Event('input', { bubbles: true }));
            el.dispatchEvent(new Event('change', { bubbles: true }));
            el.style.outline = '3px solid #E07B12';
            el.style.outlineOffset = '1px';
            return true;
          }
          return JSON.stringify({ code: put('#atndcCertNo', data.code), id: put('#mbrId', data.id) });
        })();
        """
    }

    static func parseResult(_ value: Any?) -> Result? {
        guard let s = value as? String, let data = s.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(Result.self, from: data)
    }
}
