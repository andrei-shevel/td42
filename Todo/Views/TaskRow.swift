import SwiftUI

struct TaskRow: View {
    let item: TodoItem
    /// True while the check animation plays, before `done` is actually flipped.
    var isChecking: Bool
    var onToggle: () -> Void
    var onEdit: () -> Void

    private var struck: Bool { item.done || isChecking }

    var body: some View {
        HStack(spacing: 14) {
            SquareCheckbox(isOn: struck, action: onToggle)

            Button(action: onEdit) {
                HStack(spacing: 0) {
                    Text(item.text)
                        .font(.system(size: 17))
                        .tracking(-0.2)
                        .foregroundStyle(struck ? Theme.textDimmed : Theme.text)
                        .overlay(alignment: .leading) {
                            Rectangle()
                                .fill(.white.opacity(0.4))
                                .frame(height: 1.2)
                                .scaleEffect(x: struck ? 1 : 0, anchor: .leading)
                        }
                        .animation(.easeInOut(duration: 0.26), value: struck)

                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 15)
    }
}
