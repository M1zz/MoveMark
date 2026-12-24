import SwiftUI
import Observation

@Observable
final class EditorModel {
    private(set) var image: UIImage
    private(set) var pixelatedImage: UIImage

    var annotations: [Annotation] = []
    var tool: Tool = .move
    var color: AnnotationColor = .red
    var selectedID: UUID?
    /// Annotation currently being drawn (not yet committed).
    var draft: Annotation?
    /// Annotation whose text is being edited in the label sheet.
    var editingID: UUID?

    private var undoStack: [Document] = []
    private var redoStack: [Document] = []

    init(image: UIImage) {
        let normalized = ImageProcessing.normalized(image, maxDimension: 2400)
        self.image = normalized
        self.pixelatedImage = ImageProcessing.pixelated(normalized) ?? normalized
    }

    // MARK: - Queries

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    /// The photo and its annotations as one value, for undo and for rotating or cropping.
    var document: Document {
        Document(image: image, pixelated: pixelatedImage, annotations: annotations)
    }

    var selected: Annotation? {
        guard let selectedID else { return nil }
        return annotations.first { $0.id == selectedID }
    }

    func annotation(_ id: UUID) -> Annotation? {
        annotations.first { $0.id == id }
    }

    /// Annotations to draw on screen, including the in-progress draft.
    var visibleAnnotations: [Annotation] {
        if let draft { return annotations + [draft] }
        return annotations
    }

    // MARK: - Undo

    /// Saves the current state so the next change can be undone.
    func checkpoint() {
        pushUndo(annotations)
    }

    func pushUndo(_ snapshot: [Annotation]) {
        undoStack.append(Document(image: image, pixelated: pixelatedImage, annotations: snapshot))
        if undoStack.count > 100 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(document)
        restore(previous)
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(document)
        restore(next)
    }

    private func restore(_ document: Document) {
        image = document.image
        pixelatedImage = document.pixelated
        annotations = document.annotations
        selectedID = nil
    }

    /// Swaps in a rotated or cropped photo as one undo step.
    func replaceDocument(_ document: Document) {
        checkpoint()
        restore(document)
    }

    // MARK: - Mutations

    func add(_ annotation: Annotation) {
        checkpoint()
        annotations.append(annotation)
        selectedID = annotation.id
    }

    /// Changes an annotation in place without creating an undo step.
    func update(_ id: UUID, _ change: (inout Annotation) -> Void) {
        guard let index = annotations.firstIndex(where: { $0.id == id }) else { return }
        change(&annotations[index])
    }

    /// Changes an annotation and records an undo step.
    func edit(_ id: UUID, _ change: (inout Annotation) -> Void) {
        checkpoint()
        update(id, change)
    }

    func deleteSelected() {
        guard let selectedID else { return }
        checkpoint()
        annotations.removeAll { $0.id == selectedID }
        self.selectedID = nil
    }

    func duplicateSelected() {
        guard var copy = selected else { return }
        copy.id = UUID()
        copy.translate(by: CGPoint(x: 0.04, y: 0.04))
        add(copy)
    }

    func applyColor(_ newColor: AnnotationColor) {
        color = newColor
        if let selectedID { edit(selectedID) { $0.color = newColor } }
    }

    func flipBendOfSelected() {
        guard let selectedID else { return }
        edit(selectedID) { $0.bend = $0.bend == 0 ? 0.22 : -$0.bend }
    }

    func moveSelectedInOrder(by offset: Int) {
        guard let selectedID, let index = annotations.firstIndex(where: { $0.id == selectedID }) else { return }
        let target = index + offset
        guard annotations.indices.contains(target) else { return }
        checkpoint()
        annotations.swapAt(index, target)
    }
}
