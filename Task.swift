import Foundation

struct Task: Identifiable, Codable {
    var id: Int
    var todo: String
    var completed: Bool
    var userId: Int

    var title: String { todo }
    var isCompleted: Bool { completed }
    var creationDate: Date?
    var taskDescription: String?
}

struct TodoResponse: Codable {
    let todos: [Task]
    let total: Int
    let skip: Int
    let limit: Int
}
