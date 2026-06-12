import SwiftUI
import SwiftData

@main
struct TodoMacApp: App {
    let container: ModelContainer

    init() {
        container = TodoStore.makeAppContainer()
        TodoStore.ensureDefaultList(in: container)
    }

    var body: some Scene {
        WindowGroup("Todo") {
            MacRootView()
                .preferredColorScheme(.dark)
                .frame(minWidth: 700, minHeight: 440)
        }
        .modelContainer(container)
    }
}
