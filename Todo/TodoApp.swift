import SwiftUI
import SwiftData

@main
struct TodoApp: App {
    let container: ModelContainer

    init() {
        Self.migrateLegacyStoreIfNeeded()
        container = TodoStore.makeAppContainer()
        TodoStore.ensureDefaultList(in: container)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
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
}
