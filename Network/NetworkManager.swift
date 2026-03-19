import Foundation

enum NetworkError: Error, LocalizedError {
    case invalidURL
    case serverError(String)
    case decodingError
    
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Неверный URL"
        case .serverError(let msg): return msg
        case .decodingError: return "Ошибка чтения данных с сервера"
        }
    }
}

class NetworkManager {
    static let shared = NetworkManager()
    
    private let baseURL = "http://62.233.43.45:8080"
    
    private init() {}
    
    private var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
    
    private var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
    
    // Общая функция для POST запросов, чтобы не дублировать код
    private func postRequest<T: Codable, U: Codable>(endpoint: String, body: T) async throws -> U {
        guard let url = URL(string: "\(baseURL)\(endpoint)") else { throw NetworkError.invalidURL }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else { throw NetworkError.serverError("Нет ответа") }
        
        // Читаем ответ через ServerResponse твоего сокомандника
        let serverResponse = try decoder.decode(ServerResponse<U>.self, from: data)
        
        if httpResponse.statusCode == 200 || httpResponse.statusCode == 201 {
            if let responseData = serverResponse.data { return responseData }
            throw NetworkError.decodingError
        } else {
            // Если сервер вернул ошибку (например, "Игрок уже создал игру")
            throw NetworkError.serverError(serverResponse.message ?? "Неизвестная ошибка сервера")
        }
    }
    
    // MARK: - Эндпоинты
    
    // 1. Создать пользователя
    func createUser(name: String) async throws -> UserDTO {
        let request = CreateUserRequest(name: name)
        return try await postRequest(endpoint: "/users", body: request)
    }
    
    // 2. Создать игру (Вернет GameDTO с joinCode)
    func createGame(hostID: UUID) async throws -> GameDTO {
        let request = CreateGameRequest(hostID: hostID)
        return try await postRequest(endpoint: "/games", body: request)
    }
    
    // 3. Подключиться к игре
    func joinGame(joinCode: String, playerID: UUID) async throws -> GameDTO {
        let request = JoinGameRequest(joinCode: joinCode, playerID: playerID)
        return try await postRequest(endpoint: "/games/join", body: request)
    }
    
    // 4. Отправить сообщение
    func sendMessage(request: CreateMessageRequest) async throws -> MessageDTO {
        return try await postRequest(endpoint: "/messages", body: request)
    }
    
    // 5. Получить сообщения для КОНКРЕТНОЙ игры
    func fetchMessages(for gameID: UUID) async throws -> [MessageDTO] {
        // Заметь: мы передаем gameID в URL, чтобы не получать чужие сообщения!
        guard let url = URL(string: "\(baseURL)/messages?gameID=\(gameID.uuidString)") else {
            throw NetworkError.invalidURL
        }
        
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw NetworkError.serverError("Ошибка загрузки чата")
        }
        
        let serverResponse = try decoder.decode(ServerResponse<[MessageDTO]>.self, from: data)
        return serverResponse.data ?? []
    }
    
    // Получить список игроков в конкретной игре
    func fetchPlayers(for gameID: UUID) async throws -> [UserDTO] {
        guard let url = URL(string: "\(baseURL)/games/\(gameID.uuidString)/players") else {
            throw NetworkError.invalidURL
        }
        
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw NetworkError.serverError("Ошибка загрузки списка игроков")
        }
        
        let serverResponse = try decoder.decode(ServerResponse<[UserDTO]>.self, from: data)
        return serverResponse.data ?? []
    }
}
