import SwiftUI

/// Desktop counterpart of the iOS add bar: same look, plain SwiftUI
/// TextField (no software keyboard to manage on macOS). Return submits and
/// keeps focus for rapid entry; editing swaps the + for a save checkmark.
struct MacAddBar: View {
    var editingItem: TodoItem?
    var onCommit: (String) -> Void

    @State private var text = ""
    @FocusState private var focused: Bool

    private var isEditing: Bool { editingItem != nil }

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                .foregroundStyle(.white.opacity(0.28))
                .frame(width: 18, height: 18)

            TextField(isEditing ? "Edit task" : "Add a task", text: $text)
                .textFieldStyle(.plain)
                .focused($focused)
                .font(.system(size: 14))
                .foregroundStyle(Theme.ink)
                .onSubmit(submit)

            Button(action: submit) {
                Text(isEditing ? "✓" : "+")
                    .font(.system(size: isEditing ? 12 : 15, design: .monospaced))
                    .foregroundStyle(Theme.background)
                    .frame(width: 24, height: 24)
                    .background(trimmed.isEmpty ? Color.white.opacity(0.08) : Theme.ink)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
            }
            .buttonStyle(.borderless)
            .disabled(trimmed.isEmpty)
            .animation(.easeOut(duration: 0.15), value: trimmed.isEmpty)
            .accessibilityLabel(isEditing ? "Save task" : "Add task")
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.white.opacity(focused ? 0.18 : 0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
        .padding(.horizontal, 16)
        .onChange(of: editingItem?.persistentModelID) { _, _ in
            if let item = editingItem {
                text = item.text
                focused = true
            } else {
                text = ""
            }
        }
    }

    private func submit() {
        guard !trimmed.isEmpty else { return }
        onCommit(trimmed)
        text = ""
        if !isEditing { focused = true }
    }
}
