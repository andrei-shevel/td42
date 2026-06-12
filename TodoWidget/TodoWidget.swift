import WidgetKit
import SwiftUI
import SwiftData
import AppIntents

// MARK: - Configuration intent (long-press the widget → Edit → pick a list)

struct ListEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "List"
    static let defaultQuery = ListEntityQuery()

    var id: String
    var name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct ListEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ListEntity] {
        Self.allEntities().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [ListEntity] {
        Self.allEntities()
    }

    func defaultResult() async -> ListEntity? {
        Self.allEntities().first
    }

    static func allEntities() -> [ListEntity] {
        guard let container = try? TodoStore.makeContainer() else { return [] }
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<TodoList>(sortBy: [SortDescriptor(\.sortOrder)])
        let lists = (try? context.fetch(descriptor)) ?? []
        return lists.map { ListEntity(id: $0.uid, name: $0.name) }
    }
}

struct SelectListIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Select List"
    static let description = IntentDescription("Choose which list the widget shows.")

    @Parameter(title: "List")
    var list: ListEntity?
}

// MARK: - Timeline

struct TaskEntry: TimelineEntry {
    let date: Date
    let listUID: String
    let listName: String
    let colorHex: String
    let tasks: [String]
}

struct TodoTimelineProvider: AppIntentTimelineProvider {
    private static let sample = TaskEntry(
        date: .now,
        listUID: "",
        listName: "TODO",
        colorHex: ListColor.defaultHex,
        tasks: ["Water the plants", "Renew passport", "Buy coffee beans"]
    )

    func placeholder(in context: Context) -> TaskEntry {
        Self.sample
    }

    func snapshot(for configuration: SelectListIntent, in context: Context) async -> TaskEntry {
        let entry = fetchEntry(listUID: configuration.list?.id)
        if context.isPreview && entry.tasks.isEmpty {
            return Self.sample
        }
        return entry
    }

    func timeline(for configuration: SelectListIntent, in context: Context) async -> Timeline<TaskEntry> {
        // The app reloads timelines on every change; no self-refresh needed.
        Timeline(entries: [fetchEntry(listUID: configuration.list?.id)], policy: .never)
    }

    private func fetchEntry(listUID: String?) -> TaskEntry {
        guard let container = try? TodoStore.makeContainer() else {
            return TaskEntry(date: .now, listUID: "", listName: "TODO", colorHex: ListColor.defaultHex, tasks: [])
        }
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<TodoList>(sortBy: [SortDescriptor(\.sortOrder)])
        let lists = (try? context.fetch(descriptor)) ?? []
        guard let list = lists.first(where: { $0.uid == listUID }) ?? lists.first else {
            return TaskEntry(date: .now, listUID: "", listName: "TODO", colorHex: ListColor.defaultHex, tasks: [])
        }
        let active = list.tasks
            .filter { !$0.done }
            .sorted { $0.sortOrder < $1.sortOrder }
            .prefix(4)
            .map(\.text)
        return TaskEntry(date: .now, listUID: list.uid, listName: list.name, colorHex: list.colorHex, tasks: Array(active))
    }
}

// MARK: - View

struct TodoWidgetEntryView: View {
    var entry: TaskEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(entry.listName.uppercased())
                .font(.system(size: 11, design: .monospaced))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.4))
                .lineLimit(1)

            if entry.tasks.isEmpty {
                Spacer()
                Text("all clear")
                    .font(.system(size: 11, design: .monospaced))
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.32))
                    .frame(maxWidth: .infinity, alignment: .center)
                Spacer()
            } else {
                ForEach(entry.tasks, id: \.self) { task in
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 3)
                            .strokeBorder(Color.white.opacity(0.32), lineWidth: 1.3)
                            .frame(width: 12, height: 12)
                        Text(task)
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.text)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetURL(URL(string: "dstd://list/\(entry.listUID)"))
        .containerBackground(Color(hex: entry.colorHex), for: .widget)
    }
}

struct TodoWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "TodoWidget", intent: SelectListIntent.self, provider: TodoTimelineProvider()) { entry in
            TodoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Tasks")
        .description("Top tasks from a list of your choice.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
