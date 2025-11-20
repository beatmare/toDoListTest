import Foundation
import CoreData

class TaskListInteractor: TaskListInteractorInputProtocol {
    weak var presenter: TaskListInteractorOutputProtocol?
    
    private let coreDataManager: CoreDataManager
    private let apiService: APIService
    
    init(coreDataManager: CoreDataManager = .shared, apiService: APIService = .shared) {
        self.coreDataManager = coreDataManager
        self.apiService = apiService
    }
    
    func fetchTasks() {
        coreDataManager.context.perform {
            let request: NSFetchRequest<TaskItem> = TaskItem.fetchRequest()
            let sortDescriptor = NSSortDescriptor(keyPath: \TaskItem.creationDate, ascending: true)
            request.sortDescriptors = [sortDescriptor]
            
            do {
                let tasks = try self.coreDataManager.context.fetch(request)
                if tasks.isEmpty {
                    self.fetchTasksFromAPI()
                } else {
                    DispatchQueue.main.async {
                        self.presenter?.tasksDidFetch(tasks)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.presenter?.tasksFetchDidFail(with: error)
                }
            }
        }
    }
    
    private func fetchTasksFromAPI() {
        DispatchQueue.global(qos: .background).async {
            self.apiService.fetchTasks { [weak self] result in
                guard let self = self else { return }
                switch result {
                case .success(let apiTasks):
                    self.saveAPITasksToCoreData(apiTasks)
                case .failure(let error):
                    DispatchQueue.main.async {
                        self.presenter?.tasksFetchDidFail(with: error)
                    }
                }
            }
        }
    }
    
    private func saveAPITasksToCoreData(_ apiTasks: [Task]) {
        coreDataManager.context.perform {
            let now = Date()
            var newTasksAdded = false
            for apiTask in apiTasks {
                let fetchRequest: NSFetchRequest<TaskItem> = TaskItem.fetchRequest()
                fetchRequest.predicate = NSPredicate(format: "apiId == %d", apiTask.id)
                
                do {
                    let existingTasks = try self.coreDataManager.context.fetch(fetchRequest)
                    if existingTasks.isEmpty {
                        let newTask = TaskItem(context: self.coreDataManager.context)
                        newTask.apiId = Int64(apiTask.id)
                        newTask.title = apiTask.todo
                        newTask.isCompleted = apiTask.completed
                        newTask.userId = Int64(apiTask.userId)
                        newTask.creationDate = now
                        newTasksAdded = true
                    }
                } catch {
                    print("Error checking/creating task from API: \(error)")
                }
            }
            
            if self.coreDataManager.context.hasChanges {
                self.coreDataManager.saveContext()
            }
            
            self.fetchTasks()
        }
    }
    
    func addTask(title: String, description: String?) {
        coreDataManager.context.perform {
            let newTask = TaskItem(context: self.coreDataManager.context)
            newTask.title = title
            newTask.taskDescription = description
            newTask.creationDate = Date()
            newTask.isCompleted = false
            
            self.coreDataManager.saveContext()
            DispatchQueue.main.async {
                self.presenter?.taskDidAdd()
                self.fetchTasks()
            }
        }
    }
    
    func updateTask(task: TaskItem, newTitle: String?, newDescription: String?, newIsCompleted: Bool?) {
        coreDataManager.context.perform {
            var hasChanges = false
            if let title = newTitle, task.title != title {
                task.title = title
                hasChanges = true
            }
            if let description = newDescription, task.taskDescription != description {
                task.taskDescription = description
                hasChanges = true
            }
            if let isCompleted = newIsCompleted, task.isCompleted != isCompleted {
                task.isCompleted = isCompleted
                hasChanges = true
            }
            
            if hasChanges {
                self.coreDataManager.saveContext()
                DispatchQueue.main.async {
                    self.presenter?.taskDidUpdate()
                    self.fetchTasks()
                }
            }
        }
    }
    
    func deleteTask(task: TaskItem) {
        coreDataManager.context.perform {
            self.coreDataManager.context.delete(task)
            self.coreDataManager.saveContext()
            DispatchQueue.main.async {
                self.presenter?.taskDidDelete()
                self.fetchTasks()
            }
        }
    }
}
