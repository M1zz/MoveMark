#if DEBUG
import SwiftUI

/// Opens a finished example for App Store screenshots. Debug builds only.
/// Launch with `-demoImage <file> -demoMarks <json file> -demoScreen editor|crop|export`.
struct DemoScene: View {
    private struct Mark: Decodable {
        let kind: String
        let from: [CGFloat]
        let to: [CGFloat]
        let text: String?
        let color: String
        let bend: CGFloat?
    }

    static var isRequested: Bool { UserDefaults.standard.string(forKey: "demoImage") != nil }

    private let model: EditorModel
    private let screen: String

    init() {
        let defaults = UserDefaults.standard
        model = EditorModel(image: UIImage(contentsOfFile: defaults.string(forKey: "demoImage") ?? "") ?? UIImage())
        screen = defaults.string(forKey: "demoScreen") ?? "editor"
        model.color = .blue
        if let path = defaults.string(forKey: "demoMarks"),
           let data = FileManager.default.contents(atPath: path),
           let marks = try? JSONDecoder().decode([Mark].self, from: data) {
            model.annotations = marks.compactMap { m in
                guard let kind = Tool(rawValue: m.kind)?.kind, let color = AnnotationColor(rawValue: m.color) else { return nil }
                return Annotation(kind: kind, start: CGPoint(x: m.from[0], y: m.from[1]), end: CGPoint(x: m.to[0], y: m.to[1]),
                                  text: m.text ?? "", color: color, bend: m.bend ?? 0)
            }
        }
    }

    var body: some View {
        switch screen {
        case "crop":
            CropView(document: model.document, crop: CGRect(x: 0.08, y: 0.2, width: 0.84, height: 0.58)) { _ in }
        case "export":
            ZStack {
                Color(white: 0.93).ignoresSafeArea()
                if let image = ExportRenderer.render(model: model, includeLegend: true) {
                    Image(uiImage: image).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .padding(20)
                }
            }
        default:
            EditorView(model: model)
        }
    }
}
#endif
