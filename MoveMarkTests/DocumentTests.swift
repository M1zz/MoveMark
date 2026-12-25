import XCTest
@testable import MoveMark

final class DocumentTests: XCTestCase {
    private func document(_ annotations: [Annotation] = []) -> Document {
        let image = TestImage.quadrants()
        return Document(image: image, pixelated: image, annotations: annotations)
    }

    /// The photo and the marks must turn the same way, or an arrow ends up on the wrong item.
    func testRotationTurnsPhotoAndMarksTogether() {
        // A mark on the red (top left) quarter.
        let mark = Annotation(kind: .step, start: CGPoint(x: 0.25, y: 0.25), end: CGPoint(x: 0.25, y: 0.25), color: .red)
        let turned = document([mark]).rotatedLeft()

        XCTAssertEqual(turned.image.size, CGSize(width: 100, height: 200))
        let p = turned.annotations[0].start
        XCTAssertEqual(p.x, 0.25, accuracy: 0.001)
        XCTAssertEqual(p.y, 0.75, accuracy: 0.001)
        XCTAssertEqual(TestImage.color(of: turned.image, at: p), "red")
    }

    func testFourRotationsReturnToTheStart() {
        let mark = Annotation(kind: .arrow, start: CGPoint(x: 0.1, y: 0.3), end: CGPoint(x: 0.8, y: 0.6), color: .red)
        var d = document([mark])
        for _ in 0..<4 { d = d.rotatedLeft() }
        XCTAssertEqual(d.image.size, CGSize(width: 200, height: 100))
        XCTAssertEqual(d.annotations[0].start.x, 0.1, accuracy: 0.001)
        XCTAssertEqual(d.annotations[0].end.y, 0.6, accuracy: 0.001)
        XCTAssertEqual(TestImage.color(of: d.image, at: CGPoint(x: 0.25, y: 0.25)), "red")
    }

    func testCropKeepsMarksOnTheSameSpotAndDropsTheRest() {
        // Bottom right quarter is white; one mark inside it, one far outside.
        let inside = Annotation(kind: .step, start: CGPoint(x: 0.75, y: 0.75), end: CGPoint(x: 0.75, y: 0.75), color: .red)
        let outside = Annotation(kind: .step, start: CGPoint(x: 0.1, y: 0.1), end: CGPoint(x: 0.1, y: 0.1), color: .red)
        let cropped = document([inside, outside]).cropped(to: CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5))

        XCTAssertEqual(cropped.image.size, CGSize(width: 100, height: 50))
        XCTAssertEqual(cropped.annotations.map(\.id), [inside.id])
        XCTAssertEqual(cropped.annotations[0].start.x, 0.5, accuracy: 0.001)
        XCTAssertEqual(TestImage.color(of: cropped.image, at: CGPoint(x: 0.5, y: 0.5)), "white")
    }
}
