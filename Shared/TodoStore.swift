import Foundation
import SwiftData

/// Store location shared by the app and the widget via the App Group.
enum TodoStore {
    static let appGroupID = "group.io.bearrr.dstd"

    /// Falls back to the app's own container if the group entitlement is
    /// missing (e.g. signing without capabilities), so the app still works —
    /// the widget just won't see data in that case.
    static var storeURL: URL {
        if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return group.appendingPathComponent("Todo.store")
        }
        return URL.applicationSupportDirectory.appendingPathComponent("Todo.store")
    }

    static func configuration() -> ModelConfiguration {
        ModelConfiguration(url: storeURL)
    }

    static let schema = Schema([TodoItem.self, TodoList.self])

    static func makeContainer() throws -> ModelContainer {
        try ModelContainer(for: schema, configurations: [configuration()])
    }
}
