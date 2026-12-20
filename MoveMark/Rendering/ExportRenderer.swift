import SwiftUI

/// Builds the shareable image at the photo's full resolution.
enum ExportRenderer {
    @MainActor
    static func render(model: EditorModel, includeLegend: Bool) -> UIImage? {
        let composition = ExportComposition(
            image: model.image,
            pixelated: model.pixelatedImage,
            annotations: model.annotations,
            includeLegend: includeLegend
        )
        let renderer = ImageRenderer(content: composition)
        renderer.scale = 1
        return renderer.uiImage
    }
}

struct ExportComposition: View {
    let image: UIImage
    let pixelated: UIImage
    let annotations: [Annotation]
    let includeLegend: Bool

    private struct LegendItem: Identifiable {
        let number: Int
        let annotation: Annotation
        var id: UUID { annotation.id }
    }

    private var legendItems: [LegendItem] {
        let numbers = annotations.instructionNumbers
        return annotations.compactMap { a in numbers[a.id].map { LegendItem(number: $0, annotation: a) } }
    }

    var body: some View {
        let size = image.size
        VStack(spacing: 0) {
            Canvas { context, canvasSize in
                let rect = CGRect(origin: .zero, size: canvasSize)
                context.draw(Image(uiImage: image), in: rect)
                AnnotationRenderer(imageRect: rect)
                    .draw(annotations, selectedID: nil, pixelated: Image(uiImage: pixelated), in: &context)
            }
            .frame(width: size.width, height: size.height)

            if includeLegend && !legendItems.isEmpty {
                legend(width: size.width)
            }
        }
        .environment(\.colorScheme, .light)
    }

    private func legend(width: CGFloat) -> some View {
        let font = max(width, 600) / 30
        return VStack(alignment: .leading, spacing: font * 0.6) {
            ForEach(legendItems) { item in
                HStack(alignment: .firstTextBaseline, spacing: font * 0.5) {
                    Text("\(item.number)")
                        .font(.system(size: font * 0.85, weight: .heavy, design: .rounded))
                        .foregroundStyle(item.annotation.color.contrastingText)
                        .frame(width: font * 1.5, height: font * 1.5)
                        .background(Circle().fill(item.annotation.color.color))
                        .overlay(Circle().stroke(Color.black.opacity(0.15), lineWidth: 1))
                    Text(item.annotation.instructionText)
                        .font(.system(size: font, weight: .semibold))
                        .foregroundStyle(.black)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(font)
        .frame(width: width, alignment: .leading)
        .background(Color.white)
    }
}
