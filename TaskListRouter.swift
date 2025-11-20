import SwiftUI

class TaskListRouter: TaskListRouterProtocol {
    
    func presentAddTaskView(from view: ContentView) {
        print("Router: Intent to present AddTaskView.")
    }
    
    func presentEditTaskView(_ task: TaskItem, from view: ContentView) {
        print("Router: Intent to present EditTaskView for task \(task.title ?? "").")
    }
    
    static func createModule() -> ContentView {
        let coreDataManager = CoreDataManager.shared
        let apiService = APIService.shared
        
        let interactor = TaskListInteractor(coreDataManager: coreDataManager, apiService: apiService)
        let router = TaskListRouter()
        let presenter = TaskListPresenter(interactor: interactor, router: router)
        
        interactor.presenter = presenter
        
        let contentView = ContentView(presenter: presenter)
        
        return contentView
    }
}
