import SwiftUI
import SwiftData
import WidgetKit

struct TodoListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoItem.sortOrder) private var tasks: [TodoItem]

    @State private var showCompleted = false
    @State private var confirmClearCompleted = false
    @State private var editingItem: TodoItem?
    /// Tasks mid check-animation: ticked and struck through, but not yet
    /// filed under completed (the prototype waits 0.4s before moving them).
    @State private var checkingIDs: Set<PersistentIdentifier> = []

    private var active: [TodoItem] { tasks.filter { !$0.done } }
    private var completed: [TodoItem] { tasks.filter(\.done) }
    private var listIsEmpty: Bool { showCompleted ? completed.isEmpty : active.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            header

            if listIsEmpty {
                EmptyStateView()
                Spacer()
            } else {
                taskList
            }
        }
        .background(Theme.background)
        .safeAreaInset(edge: .bottom) {
            AddBar(editingItem: editingItem, onCommit: commit)
                .padding(.bottom, 8)
                .background(Theme.background)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text(showCompleted ? "TODO / COMPLETED" : "TODO")
                .font(.system(size: 12, design: .monospaced))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.4))

            Spacer()

            Menu {
                Button {
                    editingItem = nil
                    withAnimation(.easeInOut(duration: 0.25)) { showCompleted.toggle() }
                } label: {
                    let count = completed.isEmpty ? "" : " (\(completed.count))"
                    Label("\(showCompleted ? "Hide" : "Show") completed\(count)",
                          systemImage: showCompleted ? "eye.slash" : "eye")
                }
                Button(role: .destructive) {
                    confirmClearCompleted = true
                } label: {
                    Label("Clear completed", systemImage: "trash")
                }
                .disabled(completed.isEmpty)
            } label: {
                Image(systemName: "ellipsis")
                    .rotationEffect(.degrees(90))
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.65))
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 4)
        .padding(.bottom, 6)
        .frame(minHeight: 44)
        .alert(
            "Clear \(completed.count) completed task\(completed.count == 1 ? "" : "s")?",
            isPresented: $confirmClearCompleted
        ) {
            Button("Clear", role: .destructive, action: clearCompleted)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This can't be undone.")
        }
    }

    // MARK: - List

    private var taskList: some View {
        List {
            if showCompleted {
                ForEach(completed) { item in
                    TaskRow(item: item, isChecking: false, onToggle: { check(item) },
                            onEdit: { editingItem = item })
                        .listRowStyling()
                }
                .onDelete { offsets in delete(offsets, in: completed) }
            } else {
                ForEach(active) { item in
                    TaskRow(item: item, isChecking: checkingIDs.contains(item.id),
                            onToggle: { check(item) }, onEdit: { editingItem = item })
                        .listRowStyling()
                }
                .onMove(perform: moveActive)
                .onDelete { offsets in delete(offsets, in: active) }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .animation(.easeInOut(duration: 0.25), value: tasks.map(\.persistentModelID))
    }

    // MARK: - Actions

    private func commit(_ text: String) {
        if let item = editingItem {
            item.text = text
            editingItem = nil
        } else {
            add(text)
        }
        refreshWidget()
    }

    /// Flush pending changes to disk first — the widget reads the store file
    /// through its own container and won't see unsaved context changes.
    private func refreshWidget() {
        try? context.save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func add(_ text: String) {
        let minOrder = tasks.map(\.sortOrder).min() ?? 0
        let item = TodoItem(text: text, sortOrder: minOrder - 1)
        withAnimation(.easeOut(duration: 0.3)) {
            context.insert(item)
        }
    }

    private func check(_ item: TodoItem) {
        if item === editingItem { editingItem = nil }
        if item.done {
            withAnimation { item.done = false }
            refreshWidget()
            return
        }
        guard !checkingIDs.contains(item.id) else { return }
        checkingIDs.insert(item.id)
        let id = item.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            guard checkingIDs.remove(id) != nil else { return }
            withAnimation(.easeInOut(duration: 0.3)) { item.done = true }
            refreshWidget()
        }
    }

    private func delete(_ offsets: IndexSet, in group: [TodoItem]) {
        withAnimation {
            for index in offsets {
                if group[index] === editingItem { editingItem = nil }
                context.delete(group[index])
            }
        }
        refreshWidget()
    }

    private func clearCompleted() {
        withAnimation(.easeInOut(duration: 0.25)) {
            if editingItem?.done == true { editingItem = nil }
            for item in completed { context.delete(item) }
        }
        refreshWidget()
    }

    /// Reorder within the active group, reusing the group's existing sortOrder
    /// slots so completed items keep their relative positions.
    private func moveActive(from source: IndexSet, to destination: Int) {
        var reordered = active
        reordered.move(fromOffsets: source, toOffset: destination)
        let slots = active.map(\.sortOrder).sorted()
        for (slot, item) in zip(slots, reordered) {
            item.sortOrder = slot
        }
        refreshWidget()
    }
}

private extension View {
    func listRowStyling() -> some View {
        self
            .listRowBackground(Theme.background)
            .listRowSeparatorTint(Theme.hairline)
            .listRowInsets(EdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 24))
    }
}

#Preview {
    TodoListView()
        .modelContainer(for: TodoItem.self, inMemory: true)
        .preferredColorScheme(.dark)
}
