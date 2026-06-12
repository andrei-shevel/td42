import Foundation
import SwiftData

@Model
final class TodoItem {
    var text: String
    var done: Bool
    var sortOrder: Int
    var createdAt: Date
    var list: TodoList?

    init(text: String, done: Bool = false, sortOrder: Int = 0) {
        self.text = text
        self.done = done
        self.sortOrder = sortOrder
        self.createdAt = .now
    }
}
