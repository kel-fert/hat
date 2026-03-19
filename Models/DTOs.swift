import Foundation

// Базовый ответ сервера от твоего сокомандника
struct ServerResponse<T: Codable>: Codable {
    let success: Bool?
    let error: Bool?
    let message: String?
    let data: T?
}

// MARK: - Модели данных (DTO)
struct UserDTO: Codable, Identifiable {
    let id: UUID
    let name: String
}

struct GameDTO: Codable, Identifiable {
    let id: UUID
    let joinCode: String
    let status: String
}

struct MessageDTO: Codable, Identifiable {
    let id: UUID
    let messageType: String
    let payload: String
    let createdAt: Date?
}

// MARK: - Запросы (То, что мы отправляем на сервер)
struct CreateUserRequest: Codable {
    let name: String
}

struct CreateGameRequest: Codable {
    let hostID: UUID
}

struct JoinGameRequest: Codable {
    let joinCode: String
    let playerID: UUID
}

struct CreateMessageRequest: Codable {
    let messageType: String
    let payload: String
    let createdAt: Date?
    let gameID: UUID
    let playerID: UUID
}
