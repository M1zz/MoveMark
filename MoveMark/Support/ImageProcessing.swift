import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

enum ImageProcessing {
    private static let context = CIContext()

    /// Redraws the image upright at scale 1, capped to `maxDimension` pixels on the long side.
    static func normalized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let pixelSize = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let longSide = max(pixelSize.width, pixelSize.height)
        let ratio = longSide > 0 ? min(1, maxDimension / longSide) : 1
        let target = CGSize(width: (pixelSize.width * ratio).rounded(), height: (pixelSize.height * ratio).rounded())

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    /// The image turned a quarter turn counterclockwise.
    static func rotatedLeft(_ image: UIImage) -> UIImage {
        let size = image.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: size.height, height: size.width), format: format).image { context in
            context.cgContext.translateBy(x: 0, y: size.width)
            context.cgContext.rotate(by: -.pi / 2)
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    /// The part of the image inside `pixels`.
    static func cropped(_ image: UIImage, to pixels: CGRect) -> UIImage? {
        guard let cropped = image.cgImage?.cropping(to: pixels) else { return nil }
        return UIImage(cgImage: cropped, scale: 1, orientation: .up)
    }

    /// A fully pixelated copy of the image, clipped per annotation when drawing "가리기".
    static func pixelated(_ image: UIImage) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        let input = CIImage(cgImage: cgImage)

        let filter = CIFilter.pixellate()
        filter.inputImage = input.clampedToExtent()
        filter.scale = Float(max(input.extent.width, input.extent.height) / 45)
        filter.center = .zero

        guard let output = filter.outputImage?.cropped(to: input.extent),
              let result = context.createCGImage(output, from: input.extent) else { return nil }
        return UIImage(cgImage: result, scale: 1, orientation: .up)
    }
}
