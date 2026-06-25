import SwiftUI
import SwiftData
import WidgetKit

/// Horizontal pager. Page 0 is the all-lists overview, then one page per
/// list. The app opens on the first list, not the overview. List creation
/// and editing happen in a shared sheet.
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoList.sortOrder) private var lists: [TodoList]
    @State private var selection = 1
    @State private var formTarget: ListFormTarget?

    private enum ListFormTarget: Identifiable {
        case create
        case edit(TodoList)

        var id: String {
            switch self {
            case .create: return "create"
            case .edit(let list): return list.uid
            }
        }
    }

    /// Mirrors the visible page so the safe areas match it.
    private var currentColor: Color {
        if (1...lists.count).contains(selection) {
            return ListColor.color(for: lists[selection - 1].colorHex)
        }
        return Theme.background
    }

    var body: some View {
        TabView(selection: $selection) {
            ListsOverviewView(
                lists: lists,
                onSelect: { index in withAnimation { selection = index + 1 } },
                onCreateTapped: { formTarget = .create }
            )
            .tag(0)

            ForEach(Array(lists.enumerated()), id: \.element.persistentModelID) { index, list in
                TodoListView(
                    list: list,
                    onShowOverview: { withAnimation { selection = 0 } },
                    onEditList: { formTarget = .edit(list) },
                    canDeleteList: lists.count > 1,
                    onDeleteList: { deleteList(list) }
                )
                .tag(index + 1)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .ignoresSafeArea(.container, edges: .bottom)
        .background(currentColor.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.25), value: selection)
        .onOpenURL(perform: openDeepLink)
        .sheet(item: $formTarget) { target in
            switch target {
            case .create:
                ListFormView(title: "NEW LIST") { name, colorHex in
                    createList(name: name, colorHex: colorHex)
                }
            case .edit(let list):
                ListFormView(title: "EDIT LIST", name: list.name, colorHex: list.colorHex) { name, colorHex in
                    list.name = name
                    list.colorHex = colorHex
                    try? context.save()
                    WidgetCenter.shared.reloadAllTimelines()
                }
            }
        }
    }

    private func createList(name: String, colorHex: String) {
        let newPageTag = lists.count + 1
        let nextOrder = (lists.map(\.sortOrder).max() ?? -1) + 1
        let list = TodoList(name: name, colorHex: colorHex, sortOrder: nextOrder)
        context.insert(list)
        try? context.save()
        withAnimation { selection = newPageTag }
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func deleteList(_ list: TodoList) {
        guard lists.count > 1, let index = lists.firstIndex(where: { $0.persistentModelID == list.persistentModelID }) else { return }
        withAnimation {
            context.delete(list)
            try? context.save()
            // Land on the previous list (or the new first list when the
            // first one was deleted) once the pages reflow.
            selection = max(1, index)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Widget taps arrive as dstd://list/<uid>; jump to that list's page.
    private func openDeepLink(_ url: URL) {
        guard url.scheme == "dstd", url.host() == "list" else { return }
        let uid = url.lastPathComponent
        if let index = lists.firstIndex(where: { $0.uid == uid }) {
            selection = index + 1
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: [TodoItem.self, TodoList.self], inMemory: true)
        .preferredColorScheme(.dark)
}
