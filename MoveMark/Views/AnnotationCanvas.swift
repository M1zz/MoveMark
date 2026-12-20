import SwiftUI

/// Interactive drawing surface: shows the photo, renders annotations, and turns drags into edits.
struct AnnotationCanvas: View {
    @Bindable var model: EditorModel

    private enum Interaction {
        case drawing(start: CGPoint)
        case dragging(id: UUID, handle: AnnotationRenderer.Handle, original: Annotation, startLocation: CGPoint, snapshot: [Annotation])
        case idle
    }

    @State private var interaction: Interaction?
    @State private var didMove = false

    var body: some View {
        GeometryReader { geo in
            let imageRect = CGRect.aspectFit(model.image.size, in: geo.size)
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
                .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in changed(value, renderer: renderer) }
                    .onEnded { value in ended(value, renderer: renderer) }
            )
        }
    }

    // MARK: - Gesture handling

    private func begin(at location: CGPoint, renderer: AnnotationRenderer) {
        didMove = false

        // Handles of the selected annotation can be dragged with any tool.
        if let hit = renderer.hitTest(location, in: model.annotations, selectedID: model.selectedID),
           model.tool == .select || (hit.id == model.selectedID && hit.handle != .body),
           let original = model.annotation(hit.id) {
            model.selectedID = hit.id
            interaction = .dragging(id: hit.id, handle: hit.handle, original: original,
                                    startLocation: location, snapshot: model.annotations)
            return
        }

        if model.tool == .select {
            model.selectedID = nil
            interaction = .idle
        } else {
            model.selectedID = nil
            interaction = .drawing(start: renderer.normalized(location).clamped())
        }
    }

    private func changed(_ value: DragGesture.Value, renderer: AnnotationRenderer) {
        if interaction == nil { begin(at: value.startLocation, renderer: renderer) }
        let location = renderer.normalized(value.location).clamped()

        switch interaction {
        case .drawing(let start):
            guard let kind = model.tool.kind, !model.tool.isTapTool else { return }
            model.draft = Annotation(kind: kind, start: start, end: location, color: model.color,
                                     bend: kind == .move ? 0.22 : 0)

        case .dragging(let id, let handle, let original, let startLocation, _):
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

    private func ended(_ value: DragGesture.Value, renderer: AnnotationRenderer) {
        defer {
            interaction = nil
            model.draft = nil
        }
        let travel = value.location.distance(to: value.startLocation)

        switch interaction {
        case .drawing(let start):
            let tool = model.tool
            guard let kind = tool.kind else { return }
            if tool.isTapTool {
                let annotation = Annotation(kind: kind, start: start, end: start, color: model.color)
                model.add(annotation)
                if kind == .text { model.editingID = annotation.id }
            } else if travel > 12 {
                var annotation = model.draft
                    ?? Annotation(kind: kind, start: start, end: start, color: model.color)
                annotation.end = renderer.normalized(value.location).clamped()
                model.add(annotation)
                if kind == .move { model.editingID = annotation.id }
            }

        case .dragging(_, _, _, _, let snapshot):
            if didMove { model.pushUndo(snapshot) }

        case .idle, .none:
            break
        }
    }
}
