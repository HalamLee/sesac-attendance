import SwiftUI
import VisionKit

/// VisionKit DataScanner로 QR과 텍스트를 동시에 인식한다.
struct DataScannerView: UIViewControllerRepresentable {
    var isActive: Bool
    var onItems: ([RecognizedItem]) -> Void

    static var isSupported: Bool { DataScannerViewController.isSupported && DataScannerViewController.isAvailable }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr]), .text()],
            qualityLevel: .accurate,
            recognizesMultipleItems: true,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: false,
            isHighlightingEnabled: true)
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ vc: DataScannerViewController, context: Context) {
        context.coordinator.onItems = onItems
        if isActive && !vc.isScanning { try? vc.startScanning() }
        if !isActive && vc.isScanning { vc.stopScanning() }
    }

    static func dismantleUIViewController(_ vc: DataScannerViewController, coordinator: Coordinator) {
        vc.stopScanning()
    }

    func makeCoordinator() -> Coordinator { Coordinator(onItems: onItems) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onItems: ([RecognizedItem]) -> Void

        init(onItems: @escaping ([RecognizedItem]) -> Void) { self.onItems = onItems }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            onItems(allItems)
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            onItems(allItems)
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didRemove removedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            onItems(allItems)
        }
    }
}

extension RecognizedItem.Bounds {
    var rect: CGRect {
        let xs = [topLeft.x, topRight.x, bottomLeft.x, bottomRight.x]
        let ys = [topLeft.y, topRight.y, bottomLeft.y, bottomRight.y]
        return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
    }
}

/// 한 번의 인식 결과에서 출석 URL과 출석코드 후보를 뽑는다.
struct ScanFrame {
    let attendURL: AttendURL?
    let code: String?

    init(items: [RecognizedItem]) {
        var qr: (AttendURL, CGRect)?
        var texts: [RecognizedText] = []
        for item in items {
            switch item {
            case .barcode(let b):
                if qr == nil, let payload = b.payloadStringValue, let u = AttendURL(qrString: payload) {
                    qr = (u, b.bounds.rect)
                }
            case .text(let t):
                texts.append(RecognizedText(text: t.transcript, rect: t.bounds.rect))
            @unknown default:
                break
            }
        }
        attendURL = qr?.0
        code = CodeSelector.select(texts: texts, qrRect: qr?.1)
    }
}
