import SwiftUI

/// Leftmost page of the pager: every list as a tappable tile in its own
/// color, plus a tile that jumps to the creation page.
struct ListsOverviewView: View {
    let lists: [TodoList]
    var onSelect: (Int) -> Void
    var onCreateTapped: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("LISTS")
                    .font(.system(size: 12, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.4))
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 4)
            .padding(.bottom, 6)
            .frame(minHeight: 44)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Array(lists.enumerated()), id: \.element.persistentModelID) { index, list in
                        Button {
                            onSelect(index)
                        } label: {
                            ListTile(list: list)
                        }
                        .buttonStyle(.plain)
                    }

                    Button(action: onCreateTapped) {
                        newListTile
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
        .background(Theme.background.ignoresSafeArea())
    }

    private var newListTile: some View {
        VStack {
            Text("+")
                .font(.system(size: 22, design: .monospaced))
                .foregroundStyle(.white.opacity(0.35))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 96)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                .foregroundStyle(.white.opacity(0.18))
        )
        .contentShape(Rectangle())
    }
}

private struct ListTile: View {
    let list: TodoList

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(list.name)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.text)
                .lineLimit(1)

            Spacer(minLength: 0)

            Text(String(format: "%02d", list.tasks.filter { !$0.done }.count))
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 96)
        .background(Color(hex: list.colorHex).brightness(0.03))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
