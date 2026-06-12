import SwiftUI
import SwiftData

@main
struct TodoApp: App {
    let container: ModelContainer

    init() {
        Self.migrateLegacyStoreIfNeeded()
        let config = TodoStore.configuration()
        do {
            container = try ModelContainer(for: TodoItem.self, configurations: config)
        } catch {
            // The store is likely corrupted or schema-incompatible. Task data
            // is recoverable by the user (it's a todo list), so prefer a fresh
            // store over crashing on launch.
            Self.removeStore(at: TodoStore.storeURL)
            if let fresh = try? ModelContainer(for: TodoItem.self, configurations: config) {
                container = fresh
            } else {
                // Last resort: keep the app usable for this session without persistence.
                let memoryOnly = ModelConfiguration(isStoredInMemoryOnly: true)
                container = try! ModelContainer(for: TodoItem.self, configurations: memoryOnly)
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            TodoListView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(container)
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
