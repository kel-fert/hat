import SwiftUI
import Combine

@MainActor
class OnlineGameViewModel: ObservableObject {
    // Данные игрока
    @Published var myName: String = ""
    @Published var myPlayerID: UUID?
    
    // Данные игры
    @Published var joinCode: String = ""
    @Published var currentGameID: UUID?
    @Published var isHost: Bool = false
    
    // Списки
    @Published var playersInLobby: [UserDTO] = []
    @Published var messages: [MessageDTO] = []
    
    // Состояние UI
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    // Игровой процесс (пока оставим заготовки из мок-режима)
    @Published var isMyTurnToExplain: Bool = false
    @Published var currentWordToExplain: String = "Тестовое слово"
    @Published var isTurnFinished: Bool = false
    
    private var pollingTimer: Timer?
    
    // Данные для экранов результатов
    @Published var lastGuessedWord: String = "Тестовое слово"
    @Published var lastWinnerName: String = "Имя игрока"
    @Published var isGameOver: Bool = false
    
    // Временный массив для хранения очков, пока мы не получим их с сервера
    @Published var finalScores: [(name: String, score: Int)] = [
        (name: "Игрок 1", score: 5),
        (name: "Игрок 2", score: 3)
    ]
    
    // MARK: - Сетевые запросы
    
    func createGameAndHost() async -> Bool {
        isLoading = true
        errorMessage = nil
        do {
            // 1. Создаем юзера
            let user = try await NetworkManager.shared.createUser(name: myName)
            self.myPlayerID = user.id
            
            // 2. Создаем игру
            let game = try await NetworkManager.shared.createGame(hostID: user.id)
            self.currentGameID = game.id
            self.joinCode = game.joinCode
            self.isHost = true
            
            isLoading = false
            startPollingLobby() // Начинаем опрашивать лобби
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            isLoading = false
            return false
        }
    }
    
    func joinGameByCode() async -> Bool {
        isLoading = true
        errorMessage = nil
        do {
            // 1. Создаем юзера
            let user = try await NetworkManager.shared.createUser(name: myName)
            self.myPlayerID = user.id
            
            // 2. Подключаемся к игре
            let game = try await NetworkManager.shared.joinGame(joinCode: joinCode, playerID: user.id)
            self.currentGameID = game.id
            self.isHost = false
            
            isLoading = false
            startPollingLobby() // Начинаем опрашивать лобби
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            isLoading = false
            return false
        }
    }
    
    // MARK: - Лобби и Чат
    
    func startPollingLobby() {
        pollingTimer?.invalidate()
        pollingTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.fetchLobbyPlayers() }
        }
    }
    
    func startPollingChat() {
        pollingTimer?.invalidate() // Отключаем опрос лобби, включаем опрос чата
        pollingTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.fetchMessages() }
        }
    }
    
    private func fetchLobbyPlayers() {
        guard let gameID = currentGameID else { return }
        Task {
            do {
                self.playersInLobby = try await NetworkManager.shared.fetchPlayers(for: gameID)
            } catch {
                print("Ошибка лобби: \(error)")
            }
        }
    }
    
    private func fetchMessages() {
        guard let gameID = currentGameID else { return }
        Task {
            do {
                self.messages = try await NetworkManager.shared.fetchMessages(for: gameID)
            } catch {
                print("Ошибка чата: \(error)")
            }
        }
    }
    
    func sendMessage(_ text: String) {
        guard let gameID = currentGameID, let playerID = myPlayerID else { return }
        let request = CreateMessageRequest(messageType: "chat", payload: text, createdAt: Date(), gameID: gameID, playerID: playerID)
        
        // 1. Сначала проверяем, не угадал ли игрок слово ПРЯМО СЕЙЧАС
        if checkGuess(messageText: text) {
            // Если угадал, мы можем локально завершить ход, не дожидаясь ответа сервера
            self.isTurnFinished = true
            // Здесь позже добавим логику начисления очков
            print("Слово угадано! Это был \(text)")
        }
        
        Task {
            do {
                let savedMsg = try await NetworkManager.shared.sendMessage(request: request)
                self.messages.append(savedMsg)
            } catch {
                print("Ошибка отправки: \(error)")
            }
        }
    }
    
    func leaveGame() {
        pollingTimer?.invalidate()
        currentGameID = nil
        playersInLobby.removeAll()
        messages.removeAll()
    }
    
    // MARK: - Проверка слов
        
    // Функция проверки: совпадает ли текст в чате с загаданным словом
    func checkGuess(messageText: String) -> Bool {
        let normalizedInput = normalizeRussian(messageText)
        let normalizedTarget = normalizeRussian(currentWordToExplain)
        
        return normalizedInput == normalizedTarget
    }
    
    // Функция "очистки" русского текста
    private func normalizeRussian(_ text: String) -> String {
        return text
            .trimmingCharacters(in: .whitespacesAndNewlines) // Убираем случайные пробелы в начале и конце
            .lowercased()                                   // Приводим всё к строчным буквам (Арбуз -> арбуз)
            .replacingOccurrences(of: "ё", with: "е")       // Меняем все "ё" на "е"
    }
}
