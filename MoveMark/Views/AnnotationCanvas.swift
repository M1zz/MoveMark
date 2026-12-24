import SwiftUI

/// Interactive drawing surface: shows the photo, renders annotations, and turns touches into edits.
/// One finger draws or moves shapes; two fingers zoom and pan the photo.
struct AnnotationCanvas: View {
    @Bindable var model: EditorModel

    private enum Interaction {
        case drawing(start: CGPoint)
        case dragging(id: UUID, handle: AnnotationRenderer.Handle, original: Annotation, snapshot: [Annotation])
        case idle
    }

    @State private var interaction: Interaction?
    @State private var startLocation: CGPoint = .zero
    @State private var didMove = false

    /// How far the photo is zoomed in (1 = fits the screen) and how far it is shifted from the center.
    @State private var zoom: CGFloat = 1
    @State private var pan: CGSize = .zero

    private static let maxZoom: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            let fit = CGRect.aspectFit(model.image.size, in: geo.size)
            // Zooming only changes where the image sits, so drawing and hit testing follow along.
            let imageRect = CGRect(x: geo.size.width / 2 + pan.width - fit.width * zoom / 2,
                                   y: geo.size.height / 2 + pan.height - fit.height * zoom / 2,
                                   width: fit.width * zoom,
                                   height: fit.height * zoom)
            let renderer = AnnotationRenderer(imageRect: imageRect)
            // Read observed values here so SwiftUI tracks them for redraws.
            let items = model.visibleAnnotations
            let selectedID = model.selectedID
            let pixelated = Image(uiImage: model.pixelatedImage)

            ZStack {
                Image(uiImage: model.image)
                    .resizable()
                    .frame(width: imageRect.width, height: imageRect.height)
                    .position(x: imageRect.midX, y: imageRect.midY)

                Canvas { context, _ in
                    renderer.draw(items, selectedID: selectedID, pixelated: pixelated, in: &context)
                }
            }
            .clipped()
            .overlay {
                TouchSurface { event in
                    switch event {
                    case .began(let location): begin(at: location, renderer: renderer)
                    case .moved(let location): moved(to: location, renderer: renderer)
                    case .ended(let location): ended(at: location, renderer: renderer)
                    case .cancelled: cancel()
                    case .pinched(let from, let to, let scale):
                        pinch(from: from, to: to, scale: scale, fit: fit.size, container: geo.size)
                    }
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if zoom > 1 { fitButton }
            }
        }
        // A rotated or cropped photo starts over at full view.
        .onChange(of: model.image) { resetZoom() }
    }

    private var fitButton: some View {
        Button {
            withAnimation(.snappy) { resetZoom() }
        } label: {
            Label("화면에 맞추기", systemImage: "arrow.down.right.and.arrow.up.left")
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(.black.opacity(0.6), in: Capsule())
        }
        .padding(12)
    }

    // MARK: - Zoom

    private func resetZoom() {
        zoom = 1
        pan = .zero
    }

    /// Zooms around the fingers and follows them, keeping the photo from leaving the screen.
    private func pinch(from: CGPoint, to: CGPoint, scale: CGFloat, fit: CGSize, container: CGSize) {
        let newZoom = min(max(zoom * scale, 1), Self.maxZoom)
        let applied = newZoom / zoom
        let center = CGPoint(x: container.width / 2 + pan.width, y: container.height / 2 + pan.height)
        let newCenter = to - (from - center) * applied

        let limitX = max(0, (fit.width * newZoom - container.width) / 2)
        let limitY = max(0, (fit.height * newZoom - container.height) / 2)
        zoom = newZoom
        pan = CGSize(width: min(max(newCenter.x - container.width / 2, -limitX), limitX),
                     height: min(max(newCenter.y - container.height / 2, -limitY), limitY))
    }

    // MARK: - Touch handling

    private func begin(at location: CGPoint, renderer: AnnotationRenderer) {
        didMove = false
        startLocation = location

        // Handles of the selected annotation can be dragged with any tool.
        if let hit = renderer.hitTest(location, in: model.annotations, selectedID: model.selectedID),
           model.tool == .select || (hit.id == model.selectedID && hit.handle != .body),
           let original = model.annotation(hit.id) {
            model.selectedID = hit.id
            interaction = .dragging(id: hit.id, handle: hit.handle, original: original, snapshot: model.annotations)
            return
        }

        model.selectedID = nil
        if model.tool == .select {
            interaction = .idle
        } else {
            interaction = .drawing(start: renderer.normalized(location).clamped())
        }
    }

    private func moved(to point: CGPoint, renderer: AnnotationRenderer) {
        let location = renderer.normalized(point).clamped()

        switch interaction {
        case .drawing(let start):
            guard let kind = model.tool.kind, !model.tool.isTapTool else { return }
            model.draft = Annotation(kind: kind, start: start, end: location, color: model.color,
                                     bend: kind == .move ? 0.22 : 0)

        case .dragging(let id, let handle, let original, _):
            let delta = location - renderer.normalized(startLocation)
            if delta.length > 0.002 { didMove = true }
            model.update(id) { a in
                switch handle {
                case .start: a.start = (original.start + delta).clamped()
                case .end: a.end = (original.end + delta).clamped()
                case .body:
                    a.start = original.start + delta
                    a.end = original.end + delta
                }
            }

        case .idle, .none:
            break
        }
    }

    private func ended(at point: CGPoint, renderer: AnnotationRenderer) {
        defer {
            interaction = nil
            model.draft = nil
        }

        switch interaction {
        case .drawing(let start):
            let tool = model.tool
            guard let kind = tool.kind else { return }
            let annotation: Annotation
            if tool.isTapTool {
                annotation = Annotation(kind: kind, start: start, end: start, color: model.color)
            } else if point.distance(to: startLocation) > 12 {
                var drawn = model.draft ?? Annotation(kind: kind, start: start, end: start, color: model.color)
                drawn.end = renderer.normalized(point).clamped()
                annotation = drawn
            } else {
                return
            }
            model.add(annotation)
            if kind == .text || kind == .move { model.editingID = annotation.id }
            // The new shape stays selected, so with 선택 the next touch adjusts it.
            if !tool.repeats { model.tool = .select }

        case .dragging(_, _, _, let snapshot):
            if didMove { model.pushUndo(snapshot) }

        case .idle, .none:
            break
        }
    }

    /// A second finger came down: drop the stroke and put a half-moved shape back.
    private func cancel() {
        if case .dragging(let id, _, let original, _) = interaction {
            model.update(id) { $0 = original }
        }
        interaction = nil
        model.draft = nil
    }
}
