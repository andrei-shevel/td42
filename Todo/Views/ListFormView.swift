import SwiftUI

/// Sheet form shared by "new list" and "edit list": name field, color
/// swatches, and a checkmark submit button in the top-right. The sheet
/// background previews the selected color live.
struct ListFormView: View {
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
        // Creation pre-selects a random palette color; edits pre-select the
        // list's current color. Lists colored before the palette was fixed
        // get their color prepended so the selection is always visible.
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
            HStack {
                Text(title)
                    .font(.system(size: 12, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.4))

                Spacer()

                Button(action: submit) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(trimmed.isEmpty ? Color.white.opacity(0.3) : Theme.background)
                        .frame(width: 30, height: 30)
                        .background(trimmed.isEmpty ? Color.white.opacity(0.08) : Theme.ink)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(.borderless)
                .disabled(trimmed.isEmpty)
                .animation(.easeOut(duration: 0.15), value: trimmed.isEmpty)
                .accessibilityLabel("Save list")
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)

            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                        .foregroundStyle(.white.opacity(0.28))
                        .frame(width: 18, height: 18)

                    TextField("", text: $name, prompt: Text("List name").foregroundStyle(.white.opacity(0.25)))
                        .focused($focused)
                        .font(.system(size: 19))
                        .foregroundStyle(Theme.ink)
                        .submitLabel(.done)
                        .onSubmit(submit)
                }
                .padding(.horizontal, 16)
                .frame(height: 56)
                .background(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.white.opacity(focused ? 0.22 : 0.08), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .contentShape(Rectangle())
                .onTapGesture { focused = true }
                .animation(.easeOut(duration: 0.15), value: focused)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 8), spacing: 10) {
                    ForEach(colorOptions, id: \.self) { hex in
                        Button {
                            colorHex = hex
                        } label: {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(hex: hex))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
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
                .padding(.vertical, 6)
                .animation(.easeOut(duration: 0.15), value: colorHex)
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)

            Spacer()
        }
        .background(Color(hex: colorHex).ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .onAppear { focused = true }
    }

    private func submit() {
        guard !trimmed.isEmpty else { return }
        onSubmit(trimmed, colorHex)
        dismiss()
    }
}
