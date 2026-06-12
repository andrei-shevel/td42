import SwiftUI

/// Desktop-scaled empty state: the ghosted checkbox grows up, with a hint
/// line under the caption — there's room for it on a mac window.
struct MacEmptyStateView: View {
    var completedView = false

    var body: some View {
        VStack(spacing: 22) {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 2)
                CheckmarkShape()
                    .stroke(Color.white.opacity(0.18), style: StrokeStyle(lineWidth: 3.5, lineCap: .square))
                    .padding(10)
            }
            .frame(width: 60, height: 60)

            VStack(spacing: 9) {
                Text(completedView ? "nothing completed" : "all clear")
                    .font(.system(size: 14, design: .monospaced))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.4))

                Text(completedView ? "checked tasks are filed here" : "type below and press return to add a task")
                    .font(.system(size: 11, design: .monospaced))
                    .tracking(0.5)
                    .foregroundStyle(.white.opacity(0.22))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
