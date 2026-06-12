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

    /// Container for the apps, with recovery: a corrupted or incompatible
    /// store is replaced rather than crashing on launch; as a last resort the
    /// session runs in memory without persistence.
    static func makeAppContainer() -> ModelContainer {
        if let container = try? makeContainer() {
            return container
        }
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + suffix))
        }
        if let fresh = try? makeContainer() {
            return fresh
        }
        let memoryOnly = ModelConfiguration(isStoredInMemoryOnly: true)
        return try! ModelContainer(for: schema, configurations: [memoryOnly])
    }

    /// Every task belongs to a list. Create the default list on first launch
    /// and adopt any tasks created before lists existed.
    static func ensureDefaultList(in container: ModelContainer) {
        let context = ModelContext(container)
        let lists = (try? context.fetch(FetchDescriptor<TodoList>())) ?? []
        let defaultList: TodoList
        if let first = lists.min(by: { $0.sortOrder < $1.sortOrder }) {
            defaultList = first
        } else {
            defaultList = TodoList(name: "TODO", colorHex: ListColor.defaultHex, sortOrder: 0)
            context.insert(defaultList)
        }
        let orphans = (try? context.fetch(
            FetchDescriptor<TodoItem>(predicate: #Predicate { $0.list == nil })
        )) ?? []
        for task in orphans { task.list = defaultList }
        try? context.save()
    }
}
