import SwiftUI
import AppKit

/// Toolbar ellipsis button that pops its menu right-aligned — the menu's
/// right edge sits at the button's right edge and the menu expands leftward.
/// SwiftUI's Menu can't control popup anchoring, hence the AppKit drop-down.
struct RightAnchoredMenuButton: NSViewRepresentable {
    enum Entry {
        case action(String, symbol: String, enabled: Bool = true, handler: () -> Void)
        case separator
    }

    var entries: [Entry]

    func makeNSView(context: Context) -> NSButton {
        let button = NSButton()
        button.bezelStyle = .texturedRounded
        button.image = NSImage(systemSymbolName: "ellipsis", accessibilityDescription: "Actions")
        button.target = context.coordinator
        button.action = #selector(Coordinator.showMenu(_:))
        return button
    }

    func updateNSView(_ button: NSButton, context: Context) {
        context.coordinator.entries = entries
    }

    func makeCoordinator() -> Coordinator { Coordinator(entries: entries) }

    final class Coordinator: NSObject, NSMenuDelegate {
        var entries: [Entry]
        private var handlers: [Int: () -> Void] = [:]

        init(entries: [Entry]) {
            self.entries = entries
        }

        @objc func showMenu(_ sender: NSButton) {
            let menu = NSMenu()
            menu.autoenablesItems = false
            handlers.removeAll()

            for (index, entry) in entries.enumerated() {
                switch entry {
                case .separator:
                    menu.addItem(.separator())
                case .action(let title, let symbol, let enabled, let handler):
                    let item = NSMenuItem(title: title, action: #selector(performEntry(_:)), keyEquivalent: "")
                    item.target = self
                    item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
                    item.isEnabled = enabled
                    item.tag = index
                    handlers[index] = handler
                    menu.addItem(item)
                }
            }

            // Anchor the menu's top-right corner to the button's bottom-right.
            let origin = NSPoint(x: sender.bounds.maxX - menu.size.width, y: sender.bounds.maxY + 6)
            menu.popUp(positioning: nil, at: origin, in: sender)
        }

        @objc private func performEntry(_ item: NSMenuItem) {
            handlers[item.tag]?()
        }
    }
}
