import SwiftUI

/// Colors available for annotations.
enum AnnotationColor: String, CaseIterable, Identifiable {
    case red, orange, yellow, green, blue, white, black

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .red: Color(red: 0.95, green: 0.23, blue: 0.21)
        case .orange: Color(red: 1.0, green: 0.58, blue: 0.0)
        case .yellow: Color(red: 1.0, green: 0.84, blue: 0.04)
        case .green: Color(red: 0.20, green: 0.78, blue: 0.35)
        case .blue: Color(red: 0.0, green: 0.48, blue: 1.0)
        case .white: .white
        case .black: .black
        }
    }

    /// Name read out by VoiceOver.
    var title: String {
        switch self {
        case .red: String(localized: "빨강")
        case .orange: String(localized: "주황")
        case .yellow: String(localized: "노랑")
        case .green: String(localized: "초록")
        case .blue: String(localized: "파랑")
        case .white: String(localized: "하양")
        case .black: String(localized: "검정")
        }
    }

    /// Text color that stays readable on top of `color`.
    var contrastingText: Color {
        switch self {
        case .yellow, .white: .black
        default: .white
        }
    }

    /// Outline color used to keep strokes visible on busy photos.
    var halo: Color {
        switch self {
        case .white, .yellow: .black.opacity(0.55)
        default: .white.opacity(0.85)
        }
    }
}

/// Editing tools shown in the bottom toolbar.
enum Tool: String, CaseIterable, Identifiable {
    case select, move, arrow, rectangle, ellipse, text, step, pixelate, spotlight

    var id: String { rawValue }

    var title: String {
        switch self {
        case .select: String(localized: "선택")
        case .move: String(localized: "옮기기")
        case .arrow: String(localized: "화살표")
        case .rectangle: String(localized: "사각형")
        case .ellipse: String(localized: "원")
        case .text: String(localized: "텍스트")
        case .step: String(localized: "번호")
        case .pixelate: String(localized: "가리기")
        case .spotlight: String(localized: "강조")
        }
    }

    var symbol: String {
        switch self {
        case .select: "hand.point.up.left"
        case .move: "arrow.triangle.turn.up.right.circle"
        case .arrow: "arrow.up.right"
        case .rectangle: "rectangle"
        case .ellipse: "circle"
        case .text: "textformat"
        case .step: "1.circle"
        case .pixelate: "checkerboard.rectangle"
        case .spotlight: "flashlight.on.fill"
        }
    }

    /// Tools that create an annotation with a single tap instead of a drag.
    var isTapTool: Bool { self == .text || self == .step }

    /// Tools you usually use several times in a row keep going. The rest hand over to
    /// 선택 after one shape, so the next touch adjusts it instead of drawing another.
    var repeats: Bool { self == .move || self == .step || self == .pixelate }

    var kind: Annotation.Kind? {
        switch self {
        case .select: nil
        case .move: .move
        case .arrow: .arrow
        case .rectangle: .rectangle
        case .ellipse: .ellipse
        case .text: .text
        case .step: .step
        case .pixelate: .pixelate
        case .spotlight: .spotlight
        }
    }

    var hint: String {
        switch self {
        case .select: String(localized: "도형을 눌러 고르고, 끌어서 옮기세요.")
        case .move: String(localized: "옮길 물건에서 시작해 놓을 자리까지 그어주세요.")
        case .arrow: String(localized: "시작점에서 끝점까지 그어주세요.")
        case .rectangle, .ellipse: String(localized: "대각선으로 그어 영역을 지정하세요.")
        case .text: String(localized: "설명을 넣을 곳을 탭하세요.")
        case .step: String(localized: "탭할 때마다 순서 번호가 붙어요.")
        case .pixelate: String(localized: "가릴 영역을 그어주세요.")
        case .spotlight: String(localized: "강조할 영역을 그으면 나머지가 어두워져요.")
        }
    }
}

/// A single annotation. All points are normalized (0...1) to the image,
/// so the same data renders identically on screen and in the export.
struct Annotation: Identifiable, Equatable {
    enum Kind: Equatable {
        case move, arrow, rectangle, ellipse, text, step, pixelate, spotlight

        /// Kinds that take part in the shared instruction numbering.
        var isNumbered: Bool { self == .move || self == .step }

        /// Kinds defined by two points (and therefore have draggable endpoints).
        var hasEndpoints: Bool { self != .text && self != .step }

        var supportsText: Bool { self == .move || self == .text || self == .step }
        var supportsBend: Bool { self == .move || self == .arrow }
    }

    var id = UUID()
    var kind: Kind
    var start: CGPoint
    var end: CGPoint
    var text: String = ""
    var color: AnnotationColor
    /// Curve amount for arrows, relative to the arrow length. 0 = straight.
    var bend: CGFloat = 0

    mutating func translate(by delta: CGPoint) {
        start = start + delta
        end = end + delta
    }

    /// Text shown in the legend / instruction list.
    var instructionText: String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return kind == .move ? String(localized: "표시한 곳으로 옮기기") : String(localized: "표시한 부분 확인")
    }
}

extension Array where Element == Annotation {
    /// Instruction numbers shared by move and step annotations, in creation order.
    var instructionNumbers: [UUID: Int] {
        var result: [UUID: Int] = [:]
        var n = 0
        for a in self where a.kind.isNumbered {
            n += 1
            result[a.id] = n
        }
        return result
    }
}
