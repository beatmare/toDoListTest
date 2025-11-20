import SwiftUI
import CoreData

struct ContentView: View {
    @ObservedObject var presenter: TaskListPresenter
    @State private var showingAddTaskView = false
    @StateObject private var speechManager = SpeechRecognizerManager()
    @State private var speechErrorAlertMessage: String? = nil
    @State private var showingSpeechErrorAlert = false
    
    var body: some View {
        NavigationView {
        VStack {
                ZStack {
                    TextField("Поиск", text: $presenter.searchText)
                        .padding(.leading, 35)
                        .padding(.trailing, 35)
                        .frame(height: 36)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)

                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                            .padding(.leading, 12)
                        
                        Spacer()
                        
                        Button(action: {
                            if speechManager.isRecording {
                                speechManager.stopRecording()
                            } else {
                                if speechManager.availability == .authorized {
                                    speechManager.startRecording()
                                } else {
                                    speechErrorAlertMessage = "Speech recognition is not authorized. Please enable it in Settings."
                                    if speechManager.availability == .denied || speechManager.availability == .restricted {
                                    } else if speechManager.availability == .notDetermined {
                                         speechErrorAlertMessage = "Please authorize speech recognition first."
                                         speechManager.requestAuthorization()
                                    }
                                    showingSpeechErrorAlert = true
                                }
                            }
                        }) {
                            Image(systemName: speechManager.isRecording ? "stop.circle.fill" : "mic")
                                .font(.title2)
                                .foregroundColor(speechManager.isRecording ? .red : .gray)
                        }
                        .padding(.trailing, 12)
                    }

                }
                .padding(.horizontal, 20)
                
                List {
                    ForEach(presenter.filteredTasks) { task in
                        TaskRow(task: task, presenter: presenter)
                            .listRowBackground(Color.clear)
                    }
                }
                
                HStack {
                    Text("\(presenter.tasks.count) Задачи")
                        
                    Spacer()
                    Button(action: {
                        self.showingAddTaskView = true
                    }) {
                        Image(systemName: "square.and.pencil")
                            .foregroundColor(.yellow)
                            
                    }
                }
                .padding()
            }
            .navigationTitle("Задачи")
            .onAppear {
                presenter.viewDidLoad()
            }
            .onChange(of: speechManager.recognizedText) { oldValue, newValue in
                presenter.searchText = newValue
            }
            .onChange(of: speechManager.errorDescription) { oldValue, newValue in
                if let error = newValue {
                    speechErrorAlertMessage = error
                    showingSpeechErrorAlert = true
                }
            }
            .alert(isPresented: $showingSpeechErrorAlert) {
                Alert(title: Text("Speech Recognition"), message: Text(speechErrorAlertMessage ?? "An unknown error occurred."), dismissButton: .default(Text("OK")))
            }
            .sheet(isPresented: $showingAddTaskView) {
                AddTaskView(presenter: presenter, isPresented: $showingAddTaskView)
            }
        }
    }
}

struct TaskRow: View {
    @ObservedObject var task: TaskItem
    @ObservedObject var presenter: TaskListPresenter
    @State private var showingEditView = false

    private var shareableText: String {
        presenter.shareTask(task)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: task.isCompleted ? "checkmark.circle" : "circle")
                    .foregroundColor(task.isCompleted ? .yellow : .gray)
                    .font(.title2)
                VStack(alignment: .leading) {
                    Text(task.title ?? "Untitled Task")
                        .font(.headline)
                        .foregroundColor(task.isCompleted ? .gray : .primary)
                        .strikethrough(task.isCompleted, color: .gray)
                    if let description = task.taskDescription, !description.isEmpty {
                        Text(description)
                            .font(.subheadline)
                            .foregroundColor(task.isCompleted ? .gray : .secondary)
                            .strikethrough(task.isCompleted, color: .gray)
                    }
                    Text(task.creationDate ?? Date(), style: .date)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
            .onTapGesture {
                presenter.didToggleComplete(task: task)
            }
            .contextMenu {
                Button {
                    self.showingEditView = true
                } label: {
                    Label("Редактировать", systemImage: "pencil")
                }

                ShareLink(item: shareableText) {
                    Label("Поделиться", systemImage: "square.and.arrow.up")
                }

                Button(role: .destructive) {
                    presenter.didConfirmDeleteTask(task)
                } label: {
                    Label("Удалить", systemImage: "trash")
                }
            }
            .sheet(isPresented: $showingEditView) {
                EditTaskView(task: task, presenter: presenter, isPresented: $showingEditView)
            }
            
           
        }
    }
}

struct AddTaskView: View {
    @ObservedObject var presenter: TaskListPresenter
    @Binding var isPresented: Bool
    
    @State private var taskTitle: String = ""
    @State private var taskDescription: String = ""
    
    var body: some View {
        NavigationView {
            Form {
                TextField("Название", text: $taskTitle)
                TextField("Описание", text: $taskDescription)
                Button("Добавить задачу") {
                    if !taskTitle.isEmpty {
                        presenter.submitNewTask(title: taskTitle, description: taskDescription)
                        isPresented = false
                    }
                }
            }
            .navigationTitle("Новая задача")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        isPresented = false
                    }
                }
            }
        }
    }
}

struct EditTaskView: View {
    @ObservedObject var task: TaskItem
    @ObservedObject var presenter: TaskListPresenter
    @Binding var isPresented: Bool
    
    @State private var taskTitle: String
    @State private var taskDescription: String
    
    init(task: TaskItem, presenter: TaskListPresenter, isPresented: Binding<Bool>) {
        self.task = task
        self.presenter = presenter
        self._isPresented = isPresented
        _taskTitle = State(initialValue: task.title ?? "")
        _taskDescription = State(initialValue: task.taskDescription ?? "")
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Детали задачи")) {
                    TextField("Title", text: $taskTitle)
                    VStack(alignment: .leading) {
                        Text("Описание").font(.caption).foregroundColor(.gray)
                        TextEditor(text: $taskDescription)
                            .frame(height: 100)
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gray.opacity(0.2), lineWidth: 1))
                    }
                }
                
                Button("Сохранить изменения") {
                    if !taskTitle.isEmpty {
                        presenter.submitUpdatedTask(task, title: taskTitle, description: taskDescription)
                        isPresented = false
                    }
                }
            }
            .navigationTitle("Редактировать")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        isPresented = false
                    }
                }
            }
        }
    }
}

#Preview {
    TaskListRouter.createModule()
        .environment(\.managedObjectContext, CoreDataManager.shared.persistentContainer.viewContext)
}
