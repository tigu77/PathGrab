import Cocoa
import ScreenCaptureKit
import Vision

enum ScreenText {
    static let key = "ocrFallbackEnabled"
    static var enabled: Bool {
        guard #available(macOS 15.2, *) else { return false }
        return preference(in: .standard)
    }

    static func preference(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: key) as? Bool ?? true
    }

    // All positions are global display points with a top-left origin.
    static func region(point: CGPoint, visible: CGRect) -> CGRect {
        guard visible.contains(point) else { return .zero }
        let w = min(1100, visible.width)
        let x = min(max(point.x - w/2, visible.minX), visible.maxX-w)
        return CGRect(x: x, y: point.y-14, width: w, height: 28).intersection(visible).integral
    }

    @available(macOS 15.2, *)
    static func capture(_ rect: CGRect, point: CGPoint, atLeftEdge: Bool, done: @escaping (URL?) -> Void) {
        guard rect.width > 12, rect.height > 6, rect.contains(point),
              CGPreflightScreenCaptureAccess() else { done(nil); return }
        SCScreenshotManager.captureImage(in: rect) { image, _ in
            guard let image else { done(nil); return }
            DispatchQueue.global(qos: .userInitiated).async {
                autoreleasepool { done(recognize(image, rect: rect, point: point, atLeftEdge: atLeftEdge)) }
            }
        }
    }

    static func recognize(_ image: CGImage, rect: CGRect, point: CGPoint, atLeftEdge: Bool = false) -> URL? {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US", "ko-KR"]
        let handler = VNImageRequestHandler(cgImage: image)
        do { try handler.perform([request]) } catch { return nil }
        let hits = (request.results ?? []).compactMap { observation -> (String, CGRect)? in
            guard let text = observation.topCandidates(1).first, text.confidence >= 0.45 else { return nil }
            let b = observation.boundingBox
            let frame = CGRect(x: rect.minX+b.minX*rect.width, y: rect.minY+(1-b.maxY)*rect.height,
                               width: b.width*rect.width, height: b.height*rect.height)
            guard frame.insetBy(dx: -1, dy: -2).contains(point),
                  atLeftEdge || frame.minX > rect.minX+1, frame.maxX < rect.maxX-1 else { return nil }
            return (text.string,frame)
        }
        guard let (text, box) = hits.min(by: {abs($0.1.midY-point.y)<abs($1.1.midY-point.y)}) else {return nil}
        return Path.atPoint(text, box: box, point: point)
    }
}
