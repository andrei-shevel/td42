import SwiftUI

/// "all clear" — a ghosted checkbox over a quiet mono caption.
struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(Theme.fg(0.18), lineWidth: 1.5)
                CheckmarkShape()
                    .stroke(Theme.fg(0.25), style: StrokeStyle(lineWidth: 2, lineCap: .square))
                    .padding(4)
            }
            .frame(width: 26, height: 26)

            Text("all clear")
                .font(.system(size: 12, design: .monospaced))
                .tracking(1)
                .foregroundStyle(Theme.fg(0.32))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 52)
    }
}
