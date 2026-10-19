import CoreGraphics
import Vision

/// 정지 이미지 한 장에서 QR과 텍스트를 읽는다 (Apple Vision).
/// 좌표는 Vision 정규화 좌표(0~1, 원점 왼쪽 아래)라 x 방향은 화면과 같다.
enum StillImageReader {
    struct Result {
        let qrPayload: String?
        let qrRect: CGRect?
        let texts: [RecognizedText]
    }

    static func read(_ image: CGImage) throws -> Result {
        let barcode = VNDetectBarcodesRequest()
        barcode.symbologies = [.qr]

        let text = VNRecognizeTextRequest()
        text.recognitionLevel = .accurate
        text.usesLanguageCorrection = false
        text.recognitionLanguages = ["ko-KR", "en-US"]

        #if targetEnvironment(simulator)
        // 시뮬레이터에는 신경망 가속기가 없어 CPU로만 돌린다
        for request in [barcode, text] as [VNRequest] {
            if let devices = try? request.supportedComputeStageDevices {
                for (stage, list) in devices {
                    if let cpu = list.first(where: { if case .cpu = $0 { return true } else { return false } }) {
                        request.setComputeDevice(cpu, for: stage)
                    }
                }
            }
        }
        #endif

        try VNImageRequestHandler(cgImage: image).perform([barcode, text])

        let qr = barcode.results?.first { $0.payloadStringValue != nil }
        let texts = (text.results ?? []).compactMap { obs -> RecognizedText? in
            guard let top = obs.topCandidates(1).first else { return nil }
            return RecognizedText(text: top.string, rect: obs.boundingBox)
        }
        return Result(qrPayload: qr?.payloadStringValue, qrRect: qr?.boundingBox, texts: texts)
    }
}
