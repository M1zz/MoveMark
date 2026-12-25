import SwiftUI

struct EditorView: View {
    @State private var model: EditorModel
    @Environment(\.dismiss) private var dismiss
    @State private var shareItem: ShareItem?
    @State private var isCropping = false

    init(image: UIImage) {
        self.init(model: EditorModel(image: image))
    }

    init(model: EditorModel) {
        _model = State(initialValue: model)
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
            // 위 막대는 검은 캔버스 위에 놓이므로 어두운 모양으로 그려야 버튼이 보인다.
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar { topBar }
            .sheet(isPresented: editingBinding) {
                if let id = model.editingID {
                    LabelEditorView(model: model, id: id)
                        .presentationDetents([.medium])
                }
            }
            .fullScreenCover(isPresented: $isCropping) {
                CropView(document: model.document) { model.replaceDocument($0) }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.image])
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var hint: some View {
        Text(model.tool.hint)
            .font(.body.weight(.medium))
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 16))
            .padding(.top, 8)
            .padding(.horizontal, 12)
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
            // 가운데 자리는 버튼 바탕이 저절로 생기지 않아서, 버튼인 줄 알아보게 직접 그린다.
            HStack(spacing: 4) {
                historyButton("arrow.uturn.backward", label: "실행 취소", enabled: model.canUndo) { model.undo() }
                historyButton("arrow.uturn.forward", label: "다시 실행", enabled: model.canRedo) { model.redo() }
            }
            .padding(.horizontal, 6)
            .background(.white.opacity(0.16), in: Capsule())
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                model.selectedID = nil
                isCropping = true
            } label: {
                Image(systemName: "crop.rotate")
            }
            .accessibilityLabel("자르기와 회전")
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

    private func historyButton(_ symbol: String, label: LocalizedStringKey, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white.opacity(enabled ? 1 : 0.45))
                .frame(width: 44, height: 36)
        }
        .disabled(!enabled)
        .accessibilityLabel(label)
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
