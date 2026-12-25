import SwiftUI

struct EditorToolbar: View {
    @Bindable var model: EditorModel

    var body: some View {
        VStack(spacing: 10) {
            if let selected = model.selected {
                selectionActions(for: selected)
            }
            colorRow
            toolRow
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(.bar)
    }

    private var toolRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(Tool.allCases) { tool in
                    Button {
                        model.tool = tool
                        if tool != .select { model.selectedID = nil }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tool.symbol)
                                .font(.system(size: 20, weight: .medium))
                                .frame(height: 24)
                            Text(tool.title)
                                .font(.body.weight(.semibold))
                                .fixedSize()
                        }
                        .padding(.horizontal, 10)
                        .frame(minWidth: 58, minHeight: 60)
                        .foregroundStyle(model.tool == tool ? Color.white : Color.primary)
                        .background(model.tool == tool ? Color.accentColor : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
        }
    }

    private var colorRow: some View {
        HStack(spacing: 14) {
            ForEach(AnnotationColor.allCases) { c in
                Button {
                    model.applyColor(c)
                } label: {
                    Circle()
                        .fill(c.color)
                        .frame(width: 26, height: 26)
                        .overlay(Circle().stroke(Color.primary.opacity(0.25), lineWidth: 1))
                        .overlay(
                            Circle()
                                .stroke(Color.accentColor, lineWidth: 3)
                                .frame(width: 34, height: 34)
                                .opacity(model.color == c ? 1 : 0)
                        )
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(c.title)
            }
        }
    }

    private func selectionActions(for selected: Annotation) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if selected.kind.supportsText {
                    actionButton("글 수정", "character.cursor.ibeam") {
                        model.editingID = selected.id
                    }
                }
                if selected.kind.supportsBend {
                    actionButton("휘기 반전", "arrow.left.and.right.righttriangle.left.righttriangle.right") {
                        model.flipBendOfSelected()
                    }
                }
                if selected.kind.isNumbered {
                    actionButton("순서 앞으로", "arrow.up") { model.moveSelectedInOrder(by: -1) }
                    actionButton("순서 뒤로", "arrow.down") { model.moveSelectedInOrder(by: 1) }
                }
                actionButton("복제", "plus.square.on.square") { model.duplicateSelected() }
                actionButton("삭제", "trash", role: .destructive) { model.deleteSelected() }
            }
            .padding(.horizontal, 12)
        }
    }

    private func actionButton(_ title: LocalizedStringKey, _ symbol: String, role: ButtonRole? = nil, action: @escaping () -> Void) -> some View {
        Button(role: role, action: action) {
            Label(title, systemImage: symbol)
                .font(.body.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.secondary.opacity(0.15), in: Capsule())
        }
        .buttonStyle(.plain)
        .foregroundStyle(role == .destructive ? Color.red : Color.primary)
    }
}
