import SwiftUI

/// macOS sheet for creating/editing a list: same form as iOS (name field,
/// palette swatches, checkmark submit top-right) with an explicit close
/// button since mac sheets have no swipe-to-dismiss.
struct MacListFormView: View {
    let title: String
    var onSubmit: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var colorHex: String
    private let colorOptions: [String]
    @FocusState private var focused: Bool

    init(title: String, name: String = "", colorHex: String? = nil, onSubmit: @escaping (String, String) -> Void) {
        self.title = title
        self.onSubmit = onSubmit
        let initial = colorHex ?? ListColor.randomHex()
        _name = State(initialValue: name)
        _colorHex = State(initialValue: initial)
        colorOptions = ListColor.palette.contains(initial)
            ? ListColor.palette
            : [initial] + ListColor.palette
    }

    private var trimmed: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 12, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.4))

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.55))
                        .frame(width: 26, height: 26)
                        .background(Color.white.opacity(0.07))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.borderless)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Cancel")

                Button(action: submit) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(trimmed.isEmpty ? Color.white.opacity(0.3) : Theme.background)
                        .frame(width: 26, height: 26)
                        .background(trimmed.isEmpty ? Color.white.opacity(0.08) : Theme.ink)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.borderless)
                .keyboardShortcut(.defaultAction)
                .disabled(trimmed.isEmpty)
                .animation(.easeOut(duration: 0.15), value: trimmed.isEmpty)
                .accessibilityLabel("Save list")
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)

            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                        .foregroundStyle(.white.opacity(0.28))
                        .frame(width: 18, height: 18)

                    TextField("List name", text: $name)
                        .textFieldStyle(.plain)
                        .focused($focused)
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.ink)
                        .onSubmit(submit)
                }
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color.white.opacity(focused ? 0.22 : 0.08), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                    ForEach(colorOptions, id: \.self) { hex in
                        Button {
                            colorHex = hex
                        } label: {
                            RoundedRectangle(cornerRadius: 7)
                                .fill(Color(hex: hex))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7)
                                        .strokeBorder(
                                            hex == colorHex ? Theme.ink : Color.white.opacity(0.15),
                                            lineWidth: hex == colorHex ? 1.6 : 1
                                        )
                                )
                                .aspectRatio(1, contentMode: .fit)
                        }
                        .buttonStyle(.borderless)
                    }
                }
                .animation(.easeOut(duration: 0.15), value: colorHex)
            }
            .padding(.horizontal, 18)
            .padding(.top, 20)

            Spacer()
        }
        .frame(width: 400, height: 240)
        .background(Color(hex: colorHex))
        .onAppear { focused = true }
    }

    private func submit() {
        guard !trimmed.isEmpty else { return }
        onSubmit(trimmed, colorHex)
        dismiss()
    }
}
