import Foundation
import SwiftUI

protocol TaskListViewProtocol: AnyObject {
    func displayTasks(_ tasks: [TaskItem])
    func displayError(title: String, message: String)
}

protocol TaskListPresenterProtocol: ObservableObject {
    var tasks: [TaskItem] { get }
    var filteredTasks: [TaskItem] { get }
    var searchText: String { get set }

    func viewDidLoad()
    func didToggleComplete(task: TaskItem)
    func didConfirmDeleteTask(_ task: TaskItem)
    func shareTask(_ task: TaskItem) -> String

    func submitNewTask(title: String, description: String?)
    func submitUpdatedTask(_ task: TaskItem, title: String, description: String?)
}

protocol TaskListInteractorInputProtocol {
    func fetchTasks()
    func addTask(title: String, description: String?)
    func updateTask(task: TaskItem, newTitle: String?, newDescription: String?, newIsCompleted: Bool?)
    func deleteTask(task: TaskItem)
}

protocol TaskListInteractorOutputProtocol: AnyObject {
    func tasksDidFetch(_ tasks: [TaskItem])
    func tasksFetchDidFail(with error: Error)
    func taskDidAdd()
    func taskAddDidFail(with error: Error)
    func taskDidUpdate()
    func taskUpdateDidFail(with error: Error)
    func taskDidDelete()
    func taskDeleteDidFail(with error: Error)
}

protocol TaskListRouterProtocol {
    func presentAddTaskView(from view: ContentView)
    func presentEditTaskView(_ task: TaskItem, from view: ContentView)
}
