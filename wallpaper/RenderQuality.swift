import Foundation

enum RenderQuality: Int, CaseIterable {
    case high = 0, balanced = 1, performance = 2

    var title: String {
        switch self {
        case .high: return "High (Native Retina)"
        case .balanced: return "Balanced (85%)"
        case .performance: return "Performance (1920px max)"
        }
    }

    func scale(forWidth width: CGFloat, nativeScale: CGFloat) -> CGFloat {
        switch self {
        case .high: return nativeScale
        case .balanced: return nativeScale * 0.85
        case .performance: return min(nativeScale, 1920 / max(1, width))
        }
    }
}
