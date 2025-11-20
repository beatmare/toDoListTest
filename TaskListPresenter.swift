import Foundation
import Combine
import SwiftUI

class TaskListPresenter: ObservableObject, TaskListPresenterProtocol, TaskListInteractorOutputProtocol {
    
    @Published var tasks: [TaskItem] = []
    @Published var searchText: String = "" {
        didSet {
            objectWillChange.send()
        }
    }
    
    var filteredTasks: [TaskItem] {
        if searchText.isEmpty {
            return tasks
        } else {
            return tasks.filter { $0.title?.localizedCaseInsensitiveContains(searchText) ?? false }
        }
    }

    private var interactor: TaskListInteractorInputProtocol
    private var router: TaskListRouterProtocol?
    weak var view: TaskListViewProtocol?

    init(interactor: TaskListInteractorInputProtocol, router: TaskListRouterProtocol?) {
        self.interactor = interactor
        self.router = router
    }
    
    func viewDidLoad() {
        interactor.fetchTasks()
    }
    
    func submitNewTask(title: String, description: String?) {
        interactor.addTask(title: title, description: description)
    }

    func submitUpdatedTask(_ task: TaskItem, title: String, description: String?) {
        interactor.updateTask(task: task, newTitle: title, newDescription: description, newIsCompleted: task.isCompleted)
    }
    
    func didToggleComplete(task: TaskItem) {
        interactor.updateTask(task: task, newTitle: nil, newDescription: nil, newIsCompleted: !task.isCompleted)
    }
    
    func didConfirmDeleteTask(_ task: TaskItem) {
        interactor.deleteTask(task: task)
    }
    
    func shareTask(_ task: TaskItem) -> String {
        var text = task.title ?? "Task"
        if let description = task.taskDescription, !description.isEmpty {
            text += "\n\nDescription:\n\(description)"
        }
        return text
    }

    func tasksDidFetch(_ fetchedTasks: [TaskItem]) {
        DispatchQueue.main.async {
            self.tasks = fetchedTasks
        }
    }
    
    func tasksFetchDidFail(with error: Error) {
        DispatchQueue.main.async {
            print("Error fetching tasks: \(error.localizedDescription)")
        }
    }
    
    func taskDidAdd() {
        print("Task added successfully.")
    }
    
    func taskAddDidFail(with error: Error) {
        DispatchQueue.main.async {
            print("Error adding task: \(error.localizedDescription)")
        }
    }
    
    func taskDidUpdate() {
        print("Task updated successfully.")
    }
    
    func taskUpdateDidFail(with error: Error) {
        DispatchQueue.main.async {
            print("Error updating task: \(error.localizedDescription)")
        }
    }
    
    func taskDidDelete() {
        print("Task deleted successfully.")
    }
    
    func taskDeleteDidFail(with error: Error) {
        DispatchQueue.main.async {
            print("Error deleting task: \(error.localizedDescription)")
        }
    }
}
