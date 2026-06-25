import SwiftUI
import SwiftData

/// The main content pane: the selected list's tasks, mirroring the iOS list
/// screen — mono header with kebab menu, hairline rows, square checkboxes,
/// add bar at the bottom. Desktop affordances: hover-revealed delete and
/// drag reordering.
struct MacTaskView: View {
    let list: TodoList
    var onEditList: () -> Void
    var canDeleteList: Bool
    var onDeleteList: () -> Void

    @Environment(\.modelContext) private var context
    @Query private var tasks: [TodoItem]

    @State private var showCompleted = false
    @State private var confirmClearCompleted = false
    @State private var confirmDeleteList = false
    @State private var checkingIDs: Set<PersistentIdentifier> = []
    @State private var editingItem: TodoItem?

    init(
        list: TodoList,
        onEditList: @escaping () -> Void = {},
        canDeleteList: Bool = true,
        onDeleteList: @escaping () -> Void = {}
    ) {
        self.list = list
        self.onEditList = onEditList
        self.canDeleteList = canDeleteList
        self.onDeleteList = onDeleteList
        let uid = list.uid
        _tasks = Query(
            filter: #Predicate<TodoItem> { $0.list?.uid == uid },
            sort: \TodoItem.sortOrder
        )
    }

    private var active: [TodoItem] { tasks.filter { !$0.done } }
    private var completed: [TodoItem] { tasks.filter(\.done) }
    private var listIsEmpty: Bool { showCompleted ? completed.isEmpty : active.isEmpty }
    private var background: Color { ListColor.color(for: list.colorHex) }

    var body: some View {
        VStack(spacing: 0) {
            if listIsEmpty {
                MacEmptyStateView(completedView: showCompleted)
            } else {
                taskList
            }
        }
        .padding(.top, 6)
        .background(background.ignoresSafeArea())
        .navigationTitle(list.name)
        .toolbarBackground(.hidden, for: .windowToolbar)
        .safeAreaInset(edge: .bottom) {
            MacAddBar(editingItem: editingItem, onCommit: commit)
                .padding(.bottom, 12)
                .background(background)
        }
        .alert("Delete \"\(list.name)\"?", isPresented: $confirmDeleteList) {
            Button("Delete", role: .destructive, action: onDeleteList)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes the list and all of its tasks. This can't be undone.")
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                completedSwitch
            }
            ToolbarItem(placement: .primaryAction) {
                actionsMenu
            }
        }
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

    /// Segmented switch between active and completed tasks, in place of the
    /// iOS menu's show/hide action.
    private var completedSwitch: some View {
        Picker("", selection: Binding(
            get: { showCompleted },
            set: { value in
                editingItem = nil
                withAnimation(.easeInOut(duration: 0.25)) { showCompleted = value }
            }
        )) {
            Text("active").tag(false)
            Text("completed").tag(true)
        }
        .pickerStyle(.segmented)
        .font(.system(size: 11, design: .monospaced))
        .labelsHidden()
        .fixedSize()
    }

    private var actionsMenu: some View {
        RightAnchoredMenuButton(entries: [
            .action("Edit list", symbol: "square.and.pencil") { onEditList() },
            .action("Clear completed", symbol: "eraser", enabled: !completed.isEmpty) {
                confirmClearCompleted = true
            },
            .separator,
            .action("Delete list", symbol: "trash", enabled: canDeleteList) {
                confirmDeleteList = true
            },
        ])
    }

    // MARK: - List

    private var taskList: some View {
        List {
            if showCompleted {
                ForEach(completed) { item in
                    row(for: item, isChecking: false)
                }
            } else {
                ForEach(active) { item in
                    row(for: item, isChecking: checkingIDs.contains(item.id))
                }
                .onMove(perform: moveActive)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .animation(.easeInOut(duration: 0.25), value: tasks.map(\.persistentModelID))
    }

    private func row(for item: TodoItem, isChecking: Bool) -> some View {
        MacTaskRow(
            item: item,
            isChecking: isChecking,
            onToggle: { check(item) },
            onEdit: { editingItem = item },
            onDelete: { delete(item) }
        )
        .listRowBackground(Color.clear)
        .listRowSeparatorTint(Theme.hairline)
        .listRowInsets(EdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 24))
    }

    // MARK: - Actions

    private func commit(_ text: String) {
        if let item = editingItem {
            item.text = text
            editingItem = nil
        } else {
            add(text)
            if showCompleted {
                withAnimation(.easeInOut(duration: 0.25)) { showCompleted = false }
            }
        }
        try? context.save()
    }

    private func add(_ text: String) {
        let maxOrder = tasks.map(\.sortOrder).max() ?? 0
        let item = TodoItem(text: text, sortOrder: maxOrder + 1)
        item.list = list
        withAnimation(.easeOut(duration: 0.3)) {
            context.insert(item)
        }
    }

    private func check(_ item: TodoItem) {
        if item === editingItem { editingItem = nil }
        if item.done {
            withAnimation { item.done = false }
            try? context.save()
            return
        }
        guard !checkingIDs.contains(item.id) else { return }
        checkingIDs.insert(item.id)
        let id = item.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            guard checkingIDs.remove(id) != nil else { return }
            withAnimation(.easeInOut(duration: 0.3)) { item.done = true }
            try? context.save()
        }
    }

    private func delete(_ item: TodoItem) {
        if item === editingItem { editingItem = nil }
        withAnimation {
            context.delete(item)
        }
        try? context.save()
    }

    private func clearCompleted() {
        withAnimation(.easeInOut(duration: 0.25)) {
            if editingItem?.done == true { editingItem = nil }
            for item in completed { context.delete(item) }
        }
        try? context.save()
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
        try? context.save()
    }
}

/// TaskRow plus the desktop affordance from the prototype: a × that fades in
/// on hover.
private struct MacTaskRow: View {
    let item: TodoItem
    var isChecking: Bool
    var onToggle: () -> Void
    var onEdit: () -> Void
    var onDelete: () -> Void

    @State private var hovered = false

    var body: some View {
        HStack(spacing: 6) {
            TaskRow(item: item, isChecking: isChecking, onToggle: onToggle, onEdit: onEdit)

            Button(action: onDelete) {
                Text("×")
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.fg(0.5))
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .opacity(hovered ? 1 : 0)
            .accessibilityLabel("Delete task")
        }
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.18), value: hovered)
    }
}
