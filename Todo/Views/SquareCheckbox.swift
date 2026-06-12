import SwiftUI

/// The prototype's signature element: a rounded square that fills with off-white
/// while a dark checkmark draws itself in.
struct SquareCheckbox: View {
    var isOn: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(isOn ? Theme.ink : .clear)
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(isOn ? Theme.ink : .white.opacity(0.32), lineWidth: 1.6)
                CheckmarkShape()
                    .trim(from: 0, to: isOn ? 1 : 0)
                    .stroke(Theme.background, style: StrokeStyle(lineWidth: 2.2, lineCap: .square, lineJoin: .miter))
            }
            .frame(width: 20, height: 20)
            .padding(6)
            .contentShape(Rectangle())
            .animation(.easeOut(duration: 0.2), value: isOn)
        }
        .buttonStyle(.borderless)
        .padding(-6)
        .accessibilityLabel(isOn ? "Mark incomplete" : "Mark complete")
    }
}

/// The prototype's check path (M6 12.5 l3.6 3.6 L18 7.5 in a 24pt box), scaled to fit.
struct CheckmarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 24
        var path = Path()
        path.move(to: CGPoint(x: 6 * s, y: 12.5 * s))
        path.addLine(to: CGPoint(x: 9.6 * s, y: 16.1 * s))
        path.addLine(to: CGPoint(x: 18 * s, y: 7.5 * s))
        return path
    }
}
