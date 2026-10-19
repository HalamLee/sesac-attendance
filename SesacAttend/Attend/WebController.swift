import SwiftUI
import WebKit

/// 앱 안 웹 화면(WKWebView) 제어: 출석 페이지 로드, 값 채우기, 사이트 알림(alert) 중계, 이동 제한
@MainActor
final class WebController: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    @Published var isLoading = true
    @Published var fillFailed = false
    @Published var loadFailed = false
    /// 실패 원인 (화면에 작게 표시해 원인 파악용)
    @Published var loadErrorDetail: String?
    @Published var siteAlert: String?

    let webView: WKWebView
    var onSiteAlert: ((String) -> Void)?

    private let url: URL
    private var initialFill: (code: String?, id: String?)
    private var didInitialFill = false
    private var alertCompletion: (() -> Void)?

    init(url: URL, code: String?, memberID: String?) {
        self.url = url
        initialFill = (code, memberID)
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        webView.navigationDelegate = self
        webView.uiDelegate = self
        load()
    }

    func load() {
        loadFailed = false
        isLoading = true
        didInitialFill = false
        webView.load(URLRequest(url: url))
    }

    /// nil인 값은 건드리지 않는다
    func fill(code: String?, memberID: String?) {
        webView.evaluateJavaScript(FillScript.make(code: code, memberID: memberID)) { [weak self] result, _ in
            guard let self else { return }
            let r = FillScript.parseResult(result)
            self.fillFailed = r == nil || (code != nil && r?.code == false) || (memberID != nil && r?.id == false)
        }
    }

    func dismissSiteAlert() {
        alertCompletion?()
        alertCompletion = nil
        siteAlert = nil
    }

    // MARK: WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        loadFailed = false
        loadErrorDetail = nil
        if !didInitialFill, webView.url?.path == AttendURL.path {
            didInitialFill = true
            fill(code: initialFill.code, memberID: initialFill.id)
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    private func handleFailure(_ error: Error) {
        let ns = error as NSError
        // 다른 이동이 시작돼 취소된 경우(-999)와 이동 차단(102)은 실패가 아니다. 곧 이어지는 불러오기를 기다린다.
        if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCancelled { return }
        if ns.domain == "WebKitErrorDomain" && ns.code == 102 { return }
        isLoading = false
        loadFailed = true
        let failingURL = (ns.userInfo[NSURLErrorFailingURLStringErrorKey] as? String) ?? "-"
        loadErrorDetail = "\(ns.domain) \(ns.code) · \(ns.localizedDescription)"
        print("[AttendWeb] 불러오기 실패: \(ns.domain) \(ns.code) \(ns.localizedDescription) url=\(failingURL)")
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        // 최상위 화면은 새싹 https 페이지 밖으로 나가지 않는다. 새 창 열기는 막는다.
        guard let frame = navigationAction.targetFrame else { return decisionHandler(.cancel) }
        if frame.isMainFrame, let target = navigationAction.request.url, !AttendURL.allowsMainFrameNavigation(to: target) {
            print("[AttendWeb] 새싹 밖 주소라 이동을 막음: \(target.absoluteString)")
            return decisionHandler(.cancel)
        }
        decisionHandler(.allow)
    }

    // MARK: WKUIDelegate

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        alertCompletion?()
        alertCompletion = completionHandler
        siteAlert = message
        onSiteAlert?(message)
    }
}

struct AttendWebView: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
