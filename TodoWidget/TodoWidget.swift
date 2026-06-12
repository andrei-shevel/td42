import WidgetKit
import SwiftUI
import SwiftData

struct TaskEntry: TimelineEntry {
    let date: Date
    let tasks: [String]
}

struct TodoTimelineProvider: TimelineProvider {
    private static let sampleTasks = ["Water the plants", "Renew passport", "Buy coffee beans"]

    func placeholder(in context: Context) -> TaskEntry {
        TaskEntry(date: .now, tasks: Self.sampleTasks)
    }

    func getSnapshot(in context: Context, completion: @escaping (TaskEntry) -> Void) {
        var tasks = fetchActiveTasks()
        if context.isPreview && tasks.isEmpty {
            tasks = Self.sampleTasks
        }
        completion(TaskEntry(date: .now, tasks: tasks))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TaskEntry>) -> Void) {
        let entry = TaskEntry(date: .now, tasks: fetchActiveTasks())
        // The app reloads timelines on every change; no self-refresh needed.
        completion(Timeline(entries: [entry], policy: .never))
    }

    private func fetchActiveTasks() -> [String] {
        guard let container = try? ModelContainer(for: TodoItem.self, configurations: TodoStore.configuration()) else {
            return []
        }
        var descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { !$0.done },
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        descriptor.fetchLimit = 4
        let context = ModelContext(container)
        return (try? context.fetch(descriptor).map(\.text)) ?? []
    }
}

struct TodoWidgetEntryView: View {
    var entry: TaskEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TODO")
                .font(.system(size: 11, design: .monospaced))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.4))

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
        .containerBackground(Theme.background, for: .widget)
    }
}

struct TodoWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodoWidget", provider: TodoTimelineProvider()) { entry in
            TodoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Tasks")
        .description("Your top tasks at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
