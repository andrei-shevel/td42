import SwiftUI
import SwiftData

@main
struct TodoApp: App {
    let container: ModelContainer

    init() {
        Self.migrateLegacyStoreIfNeeded()
        do {
            container = try TodoStore.makeContainer()
        } catch {
            // The store is likely corrupted or schema-incompatible. Task data
            // is recoverable by the user (it's a todo list), so prefer a fresh
            // store over crashing on launch.
            Self.removeStore(at: TodoStore.storeURL)
            if let fresh = try? TodoStore.makeContainer() {
                container = fresh
            } else {
                // Last resort: keep the app usable for this session without persistence.
                let memoryOnly = ModelConfiguration(isStoredInMemoryOnly: true)
                container = try! ModelContainer(for: TodoStore.schema, configurations: [memoryOnly])
            }
        }
        Self.ensureDefaultList(in: container)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(container)
    }

    /// Every task belongs to a list. Create the default list on first launch
    /// and adopt any tasks created before lists existed.
    private static func ensureDefaultList(in container: ModelContainer) {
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

    /// Earlier builds kept the store at the SwiftData default location inside
    /// the app sandbox; copy it into the shared App Group container once.
    private static func migrateLegacyStoreIfNeeded() {
        let fm = FileManager.default
        let legacy = URL.applicationSupportDirectory.appending(path: "default.store")
        let target = TodoStore.storeURL
        guard fm.fileExists(atPath: legacy.path), !fm.fileExists(atPath: target.path) else { return }
        try? fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        for suffix in ["", "-shm", "-wal"] {
            try? fm.copyItem(
                at: URL(fileURLWithPath: legacy.path + suffix),
                to: URL(fileURLWithPath: target.path + suffix)
            )
        }
    }

    private static func removeStore(at url: URL) {
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
        }
    }
}
