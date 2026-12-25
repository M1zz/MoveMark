import XCTest
@testable import MoveMark

@MainActor
final class ExportTests: XCTestCase {
    func testExportKeepsPhotoSizeAndDrawsMarks() throws {
        let model = EditorModel(image: TestImage.quadrants())
        let plain = try XCTUnwrap(ExportRenderer.render(model: model, includeLegend: false))
        XCTAssertEqual(plain.size, CGSize(width: 200, height: 100))
        XCTAssertEqual(TestImage.color(of: plain, at: CGPoint(x: 0.75, y: 0.75)), "white")

        model.add(Annotation(kind: .rectangle, start: CGPoint(x: 0.6, y: 0.75), end: CGPoint(x: 0.9, y: 0.95), color: .blue))
        let marked = try XCTUnwrap(ExportRenderer.render(model: model, includeLegend: false))
        XCTAssertNotEqual(plain.pngData(), marked.pngData())
    }

    func testInstructionListIsAddedBelowThePhoto() throws {
        let model = EditorModel(image: TestImage.quadrants())
        model.add(Annotation(kind: .move, start: CGPoint(x: 0.2, y: 0.5), end: CGPoint(x: 0.8, y: 0.5), text: "선반 위로", color: .red))
        let image = try XCTUnwrap(ExportRenderer.render(model: model, includeLegend: true))
        XCTAssertEqual(image.size.width, 200)
        XCTAssertGreaterThan(image.size.height, 100)
    }
}
