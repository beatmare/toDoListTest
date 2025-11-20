import SwiftUI

@main
struct toDoTestApp: App {
    let persistenceController = CoreDataManager.shared

    var body: some Scene {
        WindowGroup {
            TaskListRouter.createModule()
                .environment(\.managedObjectContext, persistenceController.persistentContainer.viewContext)
                .preferredColorScheme(.dark)
        }
    }
}
