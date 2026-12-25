import XCTest
@testable import MoveMark

final class EditorModelTests: XCTestCase {
    private func makeModel() -> EditorModel { EditorModel(image: TestImage.quadrants()) }

    func testMovesAndStepsShareOneNumbering() {
        let model = makeModel()
        let move = Annotation(kind: .move, start: .zero, end: CGPoint(x: 1, y: 1), color: .red)
        let arrow = Annotation(kind: .arrow, start: .zero, end: CGPoint(x: 1, y: 1), color: .red)
        let step = Annotation(kind: .step, start: .zero, end: .zero, color: .red)
        [move, arrow, step].forEach(model.add)

        XCTAssertEqual(model.annotations.instructionNumbers, [move.id: 1, step.id: 2])

        model.selectedID = move.id
        model.deleteSelected()
        XCTAssertEqual(model.annotations.instructionNumbers, [step.id: 1])
    }

    func testUndoAndRedoRestoreAnnotations() {
        let model = makeModel()
        let move = Annotation(kind: .move, start: .zero, end: CGPoint(x: 1, y: 1), color: .red)
        model.add(move)
        model.edit(move.id) { $0.text = "선반 위로" }

        model.undo()
        XCTAssertEqual(model.annotation(move.id)?.text, "")
        model.undo()
        XCTAssertTrue(model.annotations.isEmpty)
        model.redo()
        model.redo()
        XCTAssertEqual(model.annotation(move.id)?.text, "선반 위로")
        XCTAssertFalse(model.canRedo)
    }

    func testOneUndoBringsBackTheUncroppedPhoto() {
        let model = makeModel()
        let original = model.image.size
        model.add(Annotation(kind: .step, start: CGPoint(x: 0.1, y: 0.1), end: CGPoint(x: 0.1, y: 0.1), color: .red))
        model.replaceDocument(model.document.cropped(to: CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5)))
        XCTAssertNotEqual(model.image.size, original)
        XCTAssertTrue(model.annotations.isEmpty)

        model.undo()
        XCTAssertEqual(model.image.size, original)
        XCTAssertEqual(model.annotations.count, 1)
    }

    func testOnlyRepeatedToolsStayActive() {
        XCTAssertEqual(Tool.allCases.filter(\.repeats), [.move, .step, .pixelate])
    }
}
