import UIKit

/// A 200×100 photo with a different color in each quarter, so a wrong turn or crop is visible.
enum TestImage {
    static func quadrants() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 200, height: 100), format: format).image { c in
            let quarters: [(UIColor, CGFloat, CGFloat)] = [(.red, 0, 0), (.green, 100, 0), (.blue, 0, 50), (.white, 100, 50)]
            for (color, x, y) in quarters {
                color.setFill()
                c.fill(CGRect(x: x, y: y, width: 100, height: 50))
            }
        }
    }

    static func color(of image: UIImage, at p: CGPoint) -> String {
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let x = (p.x * image.size.width).rounded(.down)
        let y = (p.y * image.size.height).rounded(.down)
        let one = image.cgImage!.cropping(to: CGRect(x: x, y: y, width: 1, height: 1))!
        context.draw(one, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        switch (pixel[0] > 128, pixel[1] > 128, pixel[2] > 128) {
        case (true, false, false): return "red"
        case (false, true, false): return "green"
        case (false, false, true): return "blue"
        case (true, true, true): return "white"
        default: return "\(pixel)"
        }
    }
}
