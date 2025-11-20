import Foundation

class APIService {
    static let shared = APIService()
    private let todosURL = URL(string: "https://dummyjson.com/todos")!

    private init() {}

    func fetchTasks(completion: @escaping (Result<[Task], Error>) -> Void) {
        URLSession.shared.dataTask(with: todosURL) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "APIServiceError", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }

            do {
                let todoResponse = try JSONDecoder().decode(TodoResponse.self, from: data)
                completion(.success(todoResponse.todos))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
}
