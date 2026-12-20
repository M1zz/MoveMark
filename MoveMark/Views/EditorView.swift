import SwiftUI

struct EditorView: View {
    @State private var model: EditorModel
    @Environment(\.dismiss) private var dismiss
    @State private var shareItem: ShareItem?

    init(image: UIImage) {
        _model = State(initialValue: EditorModel(image: image))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                AnnotationCanvas(model: model)
                    .background(Color.black)
                    .overlay(alignment: .top) { hint }

                EditorToolbar(model: model)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar { topBar }
            .sheet(isPresented: editingBinding) {
                if let id = model.editingID {
                    LabelEditorView(model: model, id: id)
                        .presentationDetents([.medium])
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.image])
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var hint: some View {
        Text(model.tool.hint)
            .font(.footnote.weight(.medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.black.opacity(0.55), in: Capsule())
            .padding(.top, 8)
            .allowsHitTesting(false)
    }

    private var editingBinding: Binding<Bool> {
        Binding(
            get: { model.editingID != nil },
            set: { if !$0 { model.editingID = nil } }
        )
    }

    @ToolbarContentBuilder
    private var topBar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("닫기") { dismiss() }
        }
        ToolbarItem(placement: .principal) {
            HStack(spacing: 20) {
                Button { model.undo() } label: { Image(systemName: "arrow.uturn.backward") }
                    .disabled(!model.canUndo)
                    .accessibilityLabel("실행 취소")
                Button { model.redo() } label: { Image(systemName: "arrow.uturn.forward") }
                    .disabled(!model.canRedo)
                    .accessibilityLabel("다시 실행")
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Menu {
                Button {
                    share(includeLegend: false)
                } label: {
                    Label("이미지만 공유", systemImage: "photo")
                }
                Button {
                    share(includeLegend: true)
                } label: {
                    Label("지시 목록 포함해서 공유", systemImage: "list.number")
                }
                .disabled(model.annotations.instructionNumbers.isEmpty)
            } label: {
                Image(systemName: "square.and.arrow.up")
            }
            .accessibilityLabel("공유")
        }
    }

    private func share(includeLegend: Bool) {
        model.selectedID = nil
        if let image = ExportRenderer.render(model: model, includeLegend: includeLegend) {
            shareItem = ShareItem(image: image)
        }
    }
}

struct ShareItem: Identifiable {
    let id = UUID()
    let image: UIImage
}
