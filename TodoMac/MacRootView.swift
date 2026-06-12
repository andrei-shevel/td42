import SwiftUI
import SwiftData

/// Standard desktop layout: lists in a left sidebar, the selected list's
/// tasks as the main content — in the iOS app's visual language.
struct MacRootView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoList.sortOrder) private var lists: [TodoList]
    @State private var selectedID: PersistentIdentifier?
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

    private var selectedList: TodoList? {
        lists.first { $0.persistentModelID == selectedID } ?? lists.first
    }

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            if let list = selectedList {
                MacTaskView(
                    list: list,
                    onEditList: { formTarget = .edit(list) },
                    canDeleteList: lists.count > 1,
                    onDeleteList: { deleteList(list) }
                )
                .id(list.persistentModelID)
            } else {
                MacEmptyStateView()
                    .background(Theme.background)
            }
        }
        .sheet(item: $formTarget) { target in
            switch target {
            case .create:
                MacListFormView(title: "NEW LIST") { name, colorHex in
                    createList(name: name, colorHex: colorHex)
                }
            case .edit(let list):
                MacListFormView(title: "EDIT LIST", name: list.name, colorHex: list.colorHex) { name, colorHex in
                    list.name = name
                    list.colorHex = colorHex
                    try? context.save()
                }
            }
        }
        .onAppear {
            if selectedID == nil { selectedID = lists.first?.persistentModelID }
        }
    }

    private var sidebar: some View {
        List(selection: $selectedID) {
            ForEach(lists) { list in
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: list.colorHex))
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
                        )
                        .frame(width: 14, height: 14)

                    Text(list.name)
                        .font(.system(size: 13))
                        .lineLimit(1)

                    Spacer(minLength: 8)

                    Text(String(format: "%02d", list.tasks.filter { !$0.done }.count))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .tag(list.persistentModelID)
                .contextMenu {
                    Button("Edit List…") { formTarget = .edit(list) }
                    Button("Delete List", role: .destructive) { deleteList(list) }
                        .disabled(lists.count == 1)
                }
            }
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 300)
        .safeAreaInset(edge: .bottom) {
            Button {
                formTarget = .create
            } label: {
                HStack(spacing: 8) {
                    Text("+")
                        .font(.system(size: 13, design: .monospaced))
                    Text("New list")
                        .font(.system(size: 13))
                    Spacer()
                }
                .foregroundStyle(.white.opacity(0.55))
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private func createList(name: String, colorHex: String) {
        let nextOrder = (lists.map(\.sortOrder).max() ?? -1) + 1
        let list = TodoList(name: name, colorHex: colorHex, sortOrder: nextOrder)
        context.insert(list)
        try? context.save()
        selectedID = list.persistentModelID
    }

    private func deleteList(_ list: TodoList) {
        guard lists.count > 1 else { return }
        let deletingSelected = list.persistentModelID == selectedList?.persistentModelID
        context.delete(list)
        try? context.save()
        if deletingSelected {
            selectedID = lists.first { $0.persistentModelID != list.persistentModelID }?.persistentModelID
        }
    }
}
