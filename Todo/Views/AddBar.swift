import SwiftUI

/// Bottom entry bar: dashed square placeholder, plain text field, and a plus
/// button that lights up once there's something to add. When `editingItem` is
/// set it becomes a save bar for that task instead.
struct AddBar: View {
    var editingItem: TodoItem?
    var onCommit: (String) -> Void

    @State private var text = ""
    @State private var focused = false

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

            SubmitRetainingTextField(
                text: $text,
                isFocused: $focused,
                placeholder: isEditing ? "Edit task" : "Add a task",
                dismissOnSubmit: isEditing,
                onSubmit: submit
            )

            Button(action: submit) {
                Text(isEditing ? "✓" : "+")
                    .font(.system(size: isEditing ? 14 : 18, design: .monospaced))
                    .foregroundStyle(Theme.background)
                    .frame(width: 28, height: 28)
                    .background(trimmed.isEmpty ? Color.white.opacity(0.08) : Theme.ink)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .disabled(trimmed.isEmpty)
            .animation(.easeOut(duration: 0.15), value: trimmed.isEmpty)
            .accessibilityLabel(isEditing ? "Save task" : "Add task")
        }
        .padding(.horizontal, 14)
        .frame(height: 52)
        .background(Color.white.opacity(0.05))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal, 16)
        .onChange(of: editingItem?.persistentModelID) { _, _ in
            if let item = editingItem {
                text = item.text
                focused = true
            } else {
                // Edit mode ended (saved or cancelled) — the keyboard stays
                // down; don't let a stale focus flag re-summon it.
                text = ""
                focused = false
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

/// UITextField wrapper that swallows the return key (`textFieldShouldReturn`
/// returns false), so submitting never starts a keyboard dismissal — plain
/// SwiftUI TextField slides the keyboard down and back up when refocused.
private struct SubmitRetainingTextField: UIViewRepresentable {
    @Binding var text: String
    @Binding var isFocused: Bool
    var placeholder: String
    var dismissOnSubmit: Bool
    var onSubmit: () -> Void

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.font = .systemFont(ofSize: 16)
        field.textColor = UIColor(Theme.ink)
        field.tintColor = UIColor(Theme.ink)
        field.returnKeyType = .done
        field.autocapitalizationType = .sentences
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.addTarget(context.coordinator, action: #selector(Coordinator.editingChanged), for: .editingChanged)
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.parent = self
        if field.text != text { field.text = text }
        field.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: UIColor.white.withAlphaComponent(0.25)]
        )
        if isFocused, !field.isFirstResponder, field.window != nil {
            DispatchQueue.main.async { field.becomeFirstResponder() }
        } else if !isFocused, field.isFirstResponder {
            DispatchQueue.main.async { field.resignFirstResponder() }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: SubmitRetainingTextField
        init(_ parent: SubmitRetainingTextField) { self.parent = parent }

        @objc func editingChanged(_ field: UITextField) {
            parent.text = field.text ?? ""
        }

        func textFieldShouldReturn(_ field: UITextField) -> Bool {
            let isEmpty = (field.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if isEmpty || parent.dismissOnSubmit {
                // Clear the binding before resigning and submitting: the
                // didEndEditing callback can arrive after SwiftUI re-renders,
                // and a stale focused=true would re-summon the keyboard.
                parent.isFocused = false
                field.resignFirstResponder()
                if !isEmpty { parent.onSubmit() }
            } else {
                parent.onSubmit()
            }
            return false
        }

        func textFieldDidBeginEditing(_ field: UITextField) {
            parent.isFocused = true
        }

        func textFieldDidEndEditing(_ field: UITextField) {
            parent.isFocused = false
        }
    }
}
