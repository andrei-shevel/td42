import Foundation
import SwiftData

@Model
final class TodoList {
    /// Stable identifier the widget configuration can reference across launches.
    var uid: String
    var name: String
    var colorHex: String
    var sortOrder: Int
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \TodoItem.list)
    var tasks: [TodoItem] = []

    init(name: String, colorHex: String, sortOrder: Int) {
        self.uid = UUID().uuidString
        self.name = name
        self.colorHex = colorHex
        self.sortOrder = sortOrder
        self.createdAt = .now
    }
}
