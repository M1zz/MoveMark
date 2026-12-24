import UIKit

/// The photo and everything drawn on it. Rotating or cropping changes all three together,
/// so annotations stay on the same spot of the picture.
struct Document {
    var image: UIImage
    var pixelated: UIImage
    var annotations: [Annotation]

    /// Turns the photo a quarter turn counterclockwise.
    func rotatedLeft() -> Document {
        Document(
            image: ImageProcessing.rotatedLeft(image),
            pixelated: ImageProcessing.rotatedLeft(pixelated),
            annotations: annotations.map { a in
                var a = a
                a.start = a.start.rotatedLeft
                a.end = a.end.rotatedLeft
                return a
            }
        )
    }

    /// Keeps only the part inside `rect` (normalized 0...1). Annotations left outside are dropped.
    func cropped(to rect: CGRect) -> Document {
        let size = image.size
        let pixels = CGRect(x: rect.minX * size.width, y: rect.minY * size.height,
                            width: rect.width * size.width, height: rect.height * size.height)
            .integral
            .intersection(CGRect(origin: .zero, size: size))
        guard pixels.width >= 1, pixels.height >= 1,
              let newImage = ImageProcessing.cropped(image, to: pixels),
              let newPixelated = ImageProcessing.cropped(pixelated, to: pixels) else { return self }

        func map(_ p: CGPoint) -> CGPoint {
            CGPoint(x: (p.x * size.width - pixels.minX) / pixels.width,
                    y: (p.y * size.height - pixels.minY) / pixels.height)
        }
        let unit = CGRect(x: 0, y: 0, width: 1, height: 1)
        let kept: [Annotation] = annotations.compactMap { a in
            var a = a
            a.start = map(a.start)
            a.end = map(a.end)
            let bounds = CGRect(corner: a.start, corner: a.end).insetBy(dx: -0.001, dy: -0.001)
            return bounds.intersects(unit) ? a : nil
        }
        return Document(image: newImage, pixelated: newPixelated, annotations: kept)
    }
}
