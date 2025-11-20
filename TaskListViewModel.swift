import Foundation
import CoreData
import Combine

class TaskListViewModel: ObservableObject {
    @Published var tasks: [TaskItem] = []
    private var cancellables = Set<AnyCancellable>()

    private let coreDataManager: CoreDataManager
    private let apiService: APIService

    init(coreDataManager: CoreDataManager = .shared, apiService: APIService = .shared) {
        self.coreDataManager = coreDataManager
        self.apiService = apiService
        fetchTasksFromCoreData()
    }

    func fetchTasksFromCoreData() {
        let request: NSFetchRequest<TaskItem> = TaskItem.fetchRequest()
        let sortDescriptor = NSSortDescriptor(keyPath: \TaskItem.creationDate, ascending: true)
        request.sortDescriptors = [sortDescriptor]

        do {
            tasks = try coreDataManager.context.fetch(request)
            if tasks.isEmpty {
                fetchTasksFromAPI()
            }
        } catch {
            print("Error fetching tasks from CoreData: \(error)")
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
                        print("Error fetching tasks from API: \(error)")
                    }
                }
            }
        }
    }

    private func saveAPITasksToCoreData(_ apiTasks: [Task]) {
        coreDataManager.context.perform {
            let now = Date()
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
                    }
                } catch {
                    print("Error checking for existing task or creating new task: \(error)")
                }
            }
            self.coreDataManager.saveContext()
            DispatchQueue.main.async {
                 self.fetchTasksFromCoreData()
            }
        }
    }
    
    func addTask(title: String, description: String?) {
        DispatchQueue.global(qos: .userInitiated).async {
            self.coreDataManager.context.perform {
                let newTask = TaskItem(context: self.coreDataManager.context)
                newTask.title = title
                newTask.taskDescription = description
                newTask.creationDate = Date()
                newTask.isCompleted = false

                self.coreDataManager.saveContext()
                DispatchQueue.main.async {
                    self.fetchTasksFromCoreData()
                }
            }
        }
    }

    func updateTask(_ task: TaskItem, title: String? = nil, description: String? = nil, isCompleted: Bool? = nil) {
        DispatchQueue.global(qos: .userInitiated).async {
            self.coreDataManager.context.perform {
                var hasChanges = false
                if let newTitle = title, task.title != newTitle {
                    task.title = newTitle
                    hasChanges = true
                }
                if let newDescription = description, task.taskDescription != newDescription {
                    task.taskDescription = newDescription
                    hasChanges = true
                }
                if let newCompletionStatus = isCompleted, task.isCompleted != newCompletionStatus {
                    task.isCompleted = newCompletionStatus
                    hasChanges = true
                }

                if hasChanges {
                    self.coreDataManager.saveContext()
                    DispatchQueue.main.async {
                        self.fetchTasksFromCoreData() 
                    }
                }
            }
        }
    }

    func deleteTask(_ task: TaskItem) {
        DispatchQueue.global(qos: .userInitiated).async {
            self.coreDataManager.context.perform {
                self.coreDataManager.context.delete(task)
                self.coreDataManager.saveContext()
                DispatchQueue.main.async {
                    self.fetchTasksFromCoreData()
                }
            }
        }
    }
    
    func deleteTask(at offsets: IndexSet) {
        DispatchQueue.global(qos: .userInitiated).async {
            self.coreDataManager.context.perform {
                offsets.map { self.tasks[$0] }.forEach(self.coreDataManager.context.delete)
                self.coreDataManager.saveContext()
                DispatchQueue.main.async {
                    self.fetchTasksFromCoreData()
                }
            }
        }
    }
}
