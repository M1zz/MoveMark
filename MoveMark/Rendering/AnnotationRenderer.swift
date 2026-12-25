import SwiftUI

/// Draws annotations into a GraphicsContext. Used by both the on-screen canvas
/// and the export composition, so what you see is exactly what you share.
struct AnnotationRenderer {
    /// Where the image sits inside the drawing surface.
    let imageRect: CGRect

    /// Size unit that scales with the image, so strokes look the same at any resolution.
    var unit: CGFloat { max(imageRect.width, imageRect.height) / 400 }

    // MARK: - Coordinate conversion

    func point(_ normalized: CGPoint) -> CGPoint {
        CGPoint(x: imageRect.minX + normalized.x * imageRect.width,
                y: imageRect.minY + normalized.y * imageRect.height)
    }

    func normalized(_ point: CGPoint) -> CGPoint {
        guard imageRect.width > 0, imageRect.height > 0 else { return .zero }
        return CGPoint(x: (point.x - imageRect.minX) / imageRect.width,
                       y: (point.y - imageRect.minY) / imageRect.height)
    }

    func rect(of a: Annotation) -> CGRect {
        CGRect(corner: point(a.start), corner: point(a.end))
    }

    // MARK: - Drawing

    func draw(_ annotations: [Annotation],
              selectedID: UUID?,
              pixelated: Image,
              in context: inout GraphicsContext) {
        let numbers = annotations.instructionNumbers
        for a in annotations {
            switch a.kind {
            case .spotlight: drawSpotlight(a, in: &context)
            case .pixelate: drawPixelate(a, pixelated: pixelated, in: &context)
            case .rectangle: drawRectangle(a, in: &context)
            case .ellipse: drawEllipse(a, in: &context)
            case .arrow: drawArrow(from: point(a.start), to: point(a.end), bend: a.bend, color: a.color, in: &context)
            case .move: drawMove(a, number: numbers[a.id], in: &context)
            case .text: drawText(a, in: &context)
            case .step: drawStep(a, number: numbers[a.id] ?? 0, in: &context)
            }
        }
        if let selectedID, let selected = annotations.first(where: { $0.id == selectedID }) {
            drawSelection(selected, in: &context)
        }
    }

    private func drawSpotlight(_ a: Annotation, in context: inout GraphicsContext) {
        let r = rect(of: a)
        let radius = 8 * unit
        var dim = Path(imageRect)
        dim.addRoundedRect(in: r, cornerSize: CGSize(width: radius, height: radius))
        context.fill(dim, with: .color(.black.opacity(0.55)), style: FillStyle(eoFill: true))
        context.stroke(Path(roundedRect: r, cornerRadius: radius), with: .color(a.color.color), lineWidth: 2 * unit)
    }

    private func drawPixelate(_ a: Annotation, pixelated: Image, in context: inout GraphicsContext) {
        let r = rect(of: a)
        let full = imageRect
        context.drawLayer { layer in
            layer.clip(to: Path(r))
            layer.draw(pixelated, in: full)
        }
    }

    private func drawRectangle(_ a: Annotation, in context: inout GraphicsContext) {
        let path = Path(roundedRect: rect(of: a), cornerRadius: 4 * unit)
        strokeWithHalo(path, color: a.color, width: 3 * unit, in: &context)
    }

    private func drawEllipse(_ a: Annotation, in context: inout GraphicsContext) {
        let path = Path(ellipseIn: rect(of: a))
        strokeWithHalo(path, color: a.color, width: 3 * unit, in: &context)
    }

    /// The signature tool: source ring → curved arrow → dashed drop target + label.
    private func drawMove(_ a: Annotation, number: Int?, in context: inout GraphicsContext) {
        let s = point(a.start)
        let e = point(a.end)
        let color = a.color
        let ringRadius = 20 * unit
        let dash = StrokeStyle(lineWidth: 3 * unit, lineCap: .round, dash: [7 * unit, 5 * unit])

        // Source: the thing to move.
        let ring = Path(ellipseIn: CGRect(x: s.x - ringRadius, y: s.y - ringRadius, width: ringRadius * 2, height: ringRadius * 2))
        context.fill(ring, with: .color(color.color.opacity(0.18)))
        context.stroke(ring, with: .color(color.halo), style: StrokeStyle(lineWidth: 5 * unit))
        context.stroke(ring, with: .color(color.color), style: dash)

        // Destination: where it should go.
        let halfW = 30 * unit
        let halfH = 22 * unit
        let target = CGRect(x: e.x - halfW, y: e.y - halfH, width: halfW * 2, height: halfH * 2)
        let targetPath = Path(roundedRect: target, cornerRadius: 8 * unit)
        context.fill(targetPath, with: .color(color.color.opacity(0.22)))
        context.stroke(targetPath, with: .color(color.halo), style: StrokeStyle(lineWidth: 5 * unit))
        context.stroke(targetPath, with: .color(color.color), style: dash)

        // Arrow between the two shapes' edges.
        let vector = e - s
        let direction = vector.normalizedVector
        let gap = 4 * unit
        let tx = direction.x != 0 ? halfW / abs(direction.x) : .infinity
        let ty = direction.y != 0 ? halfH / abs(direction.y) : .infinity
        let targetEdge = min(tx, ty)
        if vector.length > ringRadius + targetEdge + gap * 4 {
            let from = s + direction * (ringRadius + gap)
            let to = e - direction * (targetEdge + gap)
            drawArrow(from: from, to: to, bend: a.bend, color: color, in: &context)
        }

        if let number {
            drawBadge(number, color: color, center: CGPoint(x: s.x - ringRadius * 0.8, y: s.y - ringRadius * 0.8),
                      radius: 11 * unit, in: &context)
        }

        // The label sits on the far side of the target so it never covers the arrowhead.
        // When that side has no room, it goes to the other one.
        let label = a.text.isEmpty ? String(localized: "여기로") : a.text
        drawBubble(label, color: color, in: &context) { size in
            let x = e.x - size.width / 2
            let above = target.minY - 6 * unit - size.height
            let below = target.maxY + 6 * unit
            let fitsAbove = above >= imageRect.minY
            let fitsBelow = below + size.height <= imageRect.maxY
            let goesAbove = s.y > e.y ? fitsAbove || !fitsBelow : !fitsBelow
            return CGPoint(x: x, y: goesAbove ? above : below)
        }
    }

    private func drawText(_ a: Annotation, in context: inout GraphicsContext) {
        let c = point(a.start)
        let label = a.text.isEmpty ? String(localized: "텍스트") : a.text
        drawBubble(label, color: a.color, in: &context) { size in
            CGPoint(x: c.x - size.width / 2, y: c.y - size.height / 2)
        }
    }

    private func drawStep(_ a: Annotation, number: Int, in context: inout GraphicsContext) {
        let c = point(a.start)
        let radius = 14 * unit
        drawBadge(number, color: a.color, center: c, radius: radius, in: &context)
        if !a.text.isEmpty {
            drawBubble(a.text, color: a.color, in: &context) { size in
                CGPoint(x: c.x + radius + 6 * unit, y: c.y - size.height / 2)
            }
        }
    }

    // MARK: - Primitives

    func drawArrow(from s: CGPoint, to e: CGPoint, bend: CGFloat, color: AnnotationColor, in context: inout GraphicsContext) {
        let vector = e - s
        guard vector.length > 1 else { return }
        let mid = CGPoint(x: (s.x + e.x) / 2, y: (s.y + e.y) / 2)
        let control = CGPoint(x: mid.x - vector.y * bend, y: mid.y + vector.x * bend)

        let headLength = min(16 * unit, vector.length * 0.45)
        let tipDirection = (e - control).normalizedVector
        let shaftEnd = e - tipDirection * (headLength * 0.6)

        var shaft = Path()
        shaft.move(to: s)
        shaft.addQuadCurve(to: shaftEnd, control: control)

        let angle = atan2(tipDirection.y, tipDirection.x)
        let spread: CGFloat = 0.45
        var head = Path()
        head.move(to: e)
        head.addLine(to: CGPoint(x: e.x - headLength * cos(angle - spread), y: e.y - headLength * sin(angle - spread)))
        head.addLine(to: CGPoint(x: e.x - headLength * cos(angle + spread), y: e.y - headLength * sin(angle + spread)))
        head.closeSubpath()

        let width = 4 * unit
        context.stroke(shaft, with: .color(color.halo), style: StrokeStyle(lineWidth: width + 3 * unit, lineCap: .round))
        context.stroke(head, with: .color(color.halo), style: StrokeStyle(lineWidth: 3 * unit, lineJoin: .round))
        context.stroke(shaft, with: .color(color.color), style: StrokeStyle(lineWidth: width, lineCap: .round))
        context.fill(head, with: .color(color.color))
    }

    private func strokeWithHalo(_ path: Path, color: AnnotationColor, width: CGFloat, in context: inout GraphicsContext) {
        context.stroke(path, with: .color(color.halo), lineWidth: width + 3 * unit)
        context.stroke(path, with: .color(color.color), lineWidth: width)
    }

    private func drawBadge(_ number: Int, color: AnnotationColor, center: CGPoint, radius: CGFloat, in context: inout GraphicsContext) {
        let circle = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        context.fill(circle, with: .color(color.color))
        context.stroke(circle, with: .color(color.halo), lineWidth: 2 * unit)
        let text = context.resolve(
            Text("\(number)")
                .font(.system(size: radius * 1.15, weight: .heavy, design: .rounded))
                .foregroundStyle(color.contrastingText)
        )
        context.draw(text, at: center, anchor: .center)
    }

    /// Draws a rounded label. `origin` receives the bubble size and returns its top-left corner.
    private func drawBubble(_ string: String,
                            color: AnnotationColor,
                            in context: inout GraphicsContext,
                            origin: (CGSize) -> CGPoint) {
        let resolved = context.resolve(
            Text(string)
                .font(.system(size: 13 * unit, weight: .bold))
                .foregroundStyle(color.contrastingText)
        )
        let textSize = resolved.measure(in: CGSize(width: imageRect.width * 0.6, height: .greatestFiniteMagnitude))
        let padX = 7 * unit
        let padY = 4 * unit
        let size = CGSize(width: textSize.width + padX * 2, height: textSize.height + padY * 2)
        let box = CGRect(origin: origin(size), size: size).kept(inside: imageRect)
        let path = Path(roundedRect: box, cornerRadius: 6 * unit)
        context.stroke(path, with: .color(color.halo), lineWidth: 2 * unit)
        context.fill(path, with: .color(color.color))
        context.draw(resolved, in: box.insetBy(dx: padX, dy: padY))
    }

    // MARK: - Selection & hit testing (screen only)

    enum Handle { case start, end, body }

    private func selectionBounds(_ a: Annotation) -> CGRect {
        switch a.kind {
        case .text:
            let c = point(a.start)
            return CGRect(x: c.x - 60 * unit, y: c.y - 16 * unit, width: 120 * unit, height: 32 * unit)
        case .step:
            let c = point(a.start)
            return CGRect(x: c.x - 16 * unit, y: c.y - 16 * unit, width: 32 * unit, height: 32 * unit)
        default:
            return rect(of: a)
        }
    }

    private func drawSelection(_ a: Annotation, in context: inout GraphicsContext) {
        let bounds = selectionBounds(a).insetBy(dx: -8, dy: -8)
        context.stroke(Path(roundedRect: bounds, cornerRadius: 6),
                       with: .color(.white),
                       style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
        guard a.kind.hasEndpoints else { return }
        for p in [point(a.start), point(a.end)] {
            let handle = Path(ellipseIn: CGRect(x: p.x - 8, y: p.y - 8, width: 16, height: 16))
            context.fill(handle, with: .color(.white))
            context.stroke(handle, with: .color(.blue), lineWidth: 2.5)
        }
    }

    /// Finds the annotation under a touch, preferring the selected annotation's handles.
    func hitTest(_ location: CGPoint, in annotations: [Annotation], selectedID: UUID?) -> (id: UUID, handle: Handle)? {
        if let selectedID, let selected = annotations.first(where: { $0.id == selectedID }), selected.kind.hasEndpoints {
            if location.distance(to: point(selected.end)) < 24 { return (selectedID, .end) }
            if location.distance(to: point(selected.start)) < 24 { return (selectedID, .start) }
        }
        for a in annotations.reversed() {
            let hit: Bool
            switch a.kind {
            case .text, .step:
                hit = selectionBounds(a).insetBy(dx: -10, dy: -10).contains(location)
            case .arrow:
                hit = location.distance(toSegmentFrom: point(a.start), to: point(a.end)) < 22
            case .move:
                hit = location.distance(toSegmentFrom: point(a.start), to: point(a.end)) < 22
                    || location.distance(to: point(a.end)) < 34 * unit
            case .rectangle, .ellipse, .pixelate, .spotlight:
                hit = rect(of: a).insetBy(dx: -14, dy: -14).contains(location)
            }
            if hit { return (a.id, .body) }
        }
        return nil
    }
}
