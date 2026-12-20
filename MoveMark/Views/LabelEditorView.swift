import SwiftUI

/// Sheet for writing the instruction text of a move / text / step annotation.
struct LabelEditorView: View {
    @Bindable var model: EditorModel
    let id: UUID

    @State private var text = ""
    @FocusState private var focused: Bool

    private var kind: Annotation.Kind? { model.annotation(id)?.kind }

    private var suggestions: [String] {
        switch kind {
        case .move: ["여기로 옮겨주세요", "이걸 여기로", "위 칸에 올려주세요", "버려주세요", "제자리에 정리"]
        case .step: ["먼저 여기", "다음으로 여기", "마지막으로 여기"]
        default: ["여기 확인해주세요", "이 부분 수정", "주의!", "이건 그대로 두세요"]
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(kind == .move ? "예: 컵을 선반 위로" : "설명을 입력하세요", text: $text, axis: .vertical)
                        .lineLimit(1...4)
                        .focused($focused)
                }
                Section("빠른 입력") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(suggestions, id: \.self) { suggestion in
                                Button(suggestion) { text = suggestion }
                                    .buttonStyle(.bordered)
                                    .buttonBorderShape(.capsule)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle(kind == .move ? "어디로 옮길까요?" : "설명")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("건너뛰기") { model.editingID = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { save() }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                text = model.annotation(id)?.text ?? ""
                focused = true
            }
        }
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if model.annotation(id)?.text != trimmed {
            model.edit(id) { $0.text = trimmed }
        }
        model.editingID = nil
    }
}
