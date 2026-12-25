import SwiftUI

/// Crop and rotate the photo. Nothing changes in the editor until 완료.
struct CropView: View {
    private enum Grip { case topLeft, topRight, bottomLeft, bottomRight, body }

    private static let full = CGRect(x: 0, y: 0, width: 1, height: 1)

    @State private var document: Document
    /// Part of the photo to keep, normalized to the image.
    @State private var crop: CGRect
    @State private var didRotate = false
    @State private var drag: (grip: Grip, rect: CGRect)?
    @Environment(\.dismiss) private var dismiss

    private let onDone: (Document) -> Void

    init(document: Document, crop: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), onDone: @escaping (Document) -> Void) {
        _document = State(initialValue: document)
        _crop = State(initialValue: crop)
        self.onDone = onDone
    }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                // Leave a margin so the corners are easy to grab at the screen edge.
                let margin: CGFloat = 28
                let inner = CGSize(width: max(geo.size.width - margin * 2, 1),
                                   height: max(geo.size.height - margin * 2, 1))
                let imageRect = CGRect.aspectFit(document.image.size, in: inner).offsetBy(dx: margin, dy: margin)
                let renderer = AnnotationRenderer(imageRect: imageRect)
                let frame = CGRect(corner: renderer.point(crop.origin),
                                   corner: renderer.point(CGPoint(x: crop.maxX, y: crop.maxY)))
                let annotations = document.annotations
                let pixelated = Image(uiImage: document.pixelated)

                ZStack {
                    Image(uiImage: document.image)
                        .resizable()
                        .frame(width: imageRect.width, height: imageRect.height)
                        .position(x: imageRect.midX, y: imageRect.midY)

                    Canvas { context, _ in
                        renderer.draw(annotations, selectedID: nil, pixelated: pixelated, in: &context)
                        drawFrame(frame, over: imageRect, in: &context)
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if drag == nil, let grip = grip(at: value.startLocation, frame: frame) {
                                drag = (grip, crop)
                            }
                            guard let drag, imageRect.width > 0, imageRect.height > 0 else { return }
                            let delta = CGPoint(x: value.translation.width / imageRect.width,
                                                y: value.translation.height / imageRect.height)
                            let minimum = CGSize(width: min(1, 64 / imageRect.width),
                                                 height: min(1, 64 / imageRect.height))
                            crop = Self.moved(drag.rect, grip: drag.grip, by: delta, minimum: minimum)
                        }
                        .onEnded { _ in drag = nil }
                )
            }

            bar
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }

    private var bar: some View {
        HStack {
            Button("취소") { dismiss() }
            Spacer()
            Button {
                document = document.rotatedLeft()
                crop = CGRect(corner: crop.origin.rotatedLeft,
                              corner: CGPoint(x: crop.maxX, y: crop.maxY).rotatedLeft)
                didRotate = true
            } label: {
                Label("회전", systemImage: "rotate.left")
            }
            Spacer()
            Button("완료") {
                if crop != Self.full {
                    onDone(document.cropped(to: crop))
                } else if didRotate {
                    onDone(document)
                }
                dismiss()
            }
            .fontWeight(.bold)
        }
        .font(.body)
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .background(.bar)
    }

    private func drawFrame(_ frame: CGRect, over imageRect: CGRect, in context: inout GraphicsContext) {
        var dim = Path(imageRect)
        dim.addRect(frame)
        context.fill(dim, with: .color(.black.opacity(0.6)), style: FillStyle(eoFill: true))

        var thirds = Path()
        for i in 1...2 {
            let x = frame.minX + frame.width * CGFloat(i) / 3
            let y = frame.minY + frame.height * CGFloat(i) / 3
            thirds.move(to: CGPoint(x: x, y: frame.minY))
            thirds.addLine(to: CGPoint(x: x, y: frame.maxY))
            thirds.move(to: CGPoint(x: frame.minX, y: y))
            thirds.addLine(to: CGPoint(x: frame.maxX, y: y))
        }
        context.stroke(thirds, with: .color(.white.opacity(0.4)), lineWidth: 0.5)
        context.stroke(Path(frame), with: .color(.white), lineWidth: 1.5)

        for corner in [CGPoint(x: frame.minX, y: frame.minY), CGPoint(x: frame.maxX, y: frame.minY),
                       CGPoint(x: frame.minX, y: frame.maxY), CGPoint(x: frame.maxX, y: frame.maxY)] {
            let handle = Path(ellipseIn: CGRect(x: corner.x - 9, y: corner.y - 9, width: 18, height: 18))
            context.fill(handle, with: .color(.white))
            context.stroke(handle, with: .color(.black.opacity(0.35)), lineWidth: 1)
        }
    }

    private func grip(at location: CGPoint, frame: CGRect) -> Grip? {
        let corners: [(Grip, CGPoint)] = [
            (.topLeft, CGPoint(x: frame.minX, y: frame.minY)),
            (.topRight, CGPoint(x: frame.maxX, y: frame.minY)),
            (.bottomLeft, CGPoint(x: frame.minX, y: frame.maxY)),
            (.bottomRight, CGPoint(x: frame.maxX, y: frame.maxY)),
        ]
        if let nearest = corners.min(by: { $0.1.distance(to: location) < $1.1.distance(to: location) }),
           nearest.1.distance(to: location) < 36 {
            return nearest.0
        }
        return frame.contains(location) ? .body : nil
    }

    private static func moved(_ rect: CGRect, grip: Grip, by d: CGPoint, minimum: CGSize) -> CGRect {
        if grip == .body { return rect.offsetBy(dx: d.x, dy: d.y).kept(inside: full) }

        var minX = rect.minX, minY = rect.minY, maxX = rect.maxX, maxY = rect.maxY
        if grip == .topLeft || grip == .bottomLeft {
            minX = min(max(minX + d.x, 0), maxX - minimum.width)
        } else {
            maxX = max(min(maxX + d.x, 1), minX + minimum.width)
        }
        if grip == .topLeft || grip == .topRight {
            minY = min(max(minY + d.y, 0), maxY - minimum.height)
        } else {
            maxY = max(min(maxY + d.y, 1), minY + minimum.height)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}
