import SwiftUI
import Combine

@MainActor
class OnlineGameViewModel: ObservableObject {
    @AppStorage("savedPlayerID") private var savedPlayerID: String = ""
    
    @Published var myName: String = ""
    @Published var myPlayerID: UUID?
    @Published var joinCode: String = ""
    @Published var currentGameID: UUID?
    @Published var isHost: Bool = false
    @Published var playersInLobby: [UserDTO] = []
    @Published var messages: [MessageDTO] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    @Published var isGameStarted: Bool = false
    @Published var isMyTurnToExplain: Bool = false
    @Published var currentWordToExplain: String = ""
    @Published var explainPlayerName: String = ""
    @Published var isTurnFinished: Bool = false
    
    private var pollingTimer: Timer?
    private var processedMessageIDs: Set<UUID> = []
    private var wordsList: [String] = []
    private var currentTurnIndex: Int = 0
    
    @Published var lastGuessedWord: String = ""
    @Published var lastWinnerName: String = ""
    @Published var isGameOver: Bool = false
    @Published var finalScores: [(name: String, score: Int)] = []

    private func getOrCreateUser() async throws -> UUID {
        if let savedUUID = UUID(uuidString: savedPlayerID) {
            do {
                let _ = try await NetworkManager.shared.updateUser(id: savedUUID, name: myName)
                self.myPlayerID = savedUUID
                return savedUUID
            } catch {
                return try await createNewUser()
            }
        } else {
            return try await createNewUser()
        }
    }
    
    private func createNewUser() async throws -> UUID {
        let user = try await NetworkManager.shared.createUser(name: myName)
        self.savedPlayerID = user.id.uuidString
        self.myPlayerID = user.id
        return user.id
    }

    func createGameAndHost() async -> Bool {
        isLoading = true; errorMessage = nil
        do {
            let pID = try await getOrCreateUser()
            let newCode = String((0..<4).map { _ in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789".randomElement()! })
            let game = try await NetworkManager.shared.createGame(hostID: pID, joinCode: newCode)
            try await NetworkManager.shared.joinGame(gameID: game.id, playerID: pID)
            
            self.currentGameID = game.id
            self.joinCode = game.joinCode
            self.isHost = true
            isLoading = false
            startPolling()
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            isLoading = false
            return false
        }
    }
    
    func joinGameByCode() async -> Bool {
        isLoading = true; errorMessage = nil
        do {
            let pID = try await getOrCreateUser()
            let foundGame = try await NetworkManager.shared.findGame(by: joinCode)
            try await NetworkManager.shared.joinGame(gameID: foundGame.id, playerID: pID)
            
            self.currentGameID = foundGame.id
            
            // ИСПРАВЛЕНИЕ ЗДЕСЬ: База данных знает, кто хост. Если ID совпадает с твоим — ты хост!
            self.isHost = (foundGame.host.id == pID)
            
            isLoading = false
            startPolling()
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            isLoading = false
            return false
        }
    }
    
    func startPolling() {
        pollingTimer?.invalidate()
        pollingTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.fetchLobbyPlayers()
                self?.fetchMessages()
            }
        }
    }
    
    private func fetchLobbyPlayers() {
        guard let gameID = currentGameID else { return }
        Task {
            if let players = try? await NetworkManager.shared.fetchLobbyPlayers(for: gameID) {
                self.playersInLobby = players
            }
        }
    }
    
    private func fetchMessages() {
        guard let gameID = currentGameID else { return }
        Task {
            if let fetchedMessages = try? await NetworkManager.shared.fetchMessages(for: gameID) {
                self.messages = fetchedMessages
                self.processSystemMessages(fetchedMessages)
            }
        }
    }
    
    func startOnlineGame(with words: [String]) {
        guard isHost else { return }
        self.wordsList = words.shuffled()
        currentTurnIndex = 0
        startNextTurn()
    }
    
    func startNextTurn() {
        guard isHost, !playersInLobby.isEmpty else { return }
        if wordsList.isEmpty {
            sendSystemMessage(type: "sys_game_over", payload: "")
            return
        }
        let explainingPlayer = playersInLobby[currentTurnIndex % playersInLobby.count]
        let word = wordsList.removeLast()
        currentTurnIndex += 1
        sendSystemMessage(type: "sys_start_turn", payload: "\(explainingPlayer.id)|\(word)")
    }
    
    func sendChatMessage(_ text: String) {
        sendSystemMessage(type: "chat", payload: text)
    }
    
    private func sendSystemMessage(type: String, payload: String) {
        guard let gameID = currentGameID, let playerID = myPlayerID else { return }
        let request = CreateMessageRequest(messageType: type, payload: payload, gameID: gameID, playerID: playerID)
        Task { try? await NetworkManager.shared.sendMessage(request: request) }
    }
    
    private func processSystemMessages(_ newMessages: [MessageDTO]) {
        for msg in newMessages {
            if processedMessageIDs.contains(msg.id) { continue }
            processedMessageIDs.insert(msg.id)
            
            switch msg.messageType {
            case "sys_start_turn":
                let parts = msg.payload.components(separatedBy: "|")
                if parts.count == 2, let pID = UUID(uuidString: parts[0]) {
                    self.currentWordToExplain = parts[1]
                    self.isMyTurnToExplain = (pID == self.myPlayerID)
                    self.explainPlayerName = playersInLobby.first(where: { $0.id == pID })?.userName ?? "Кто-то"
                    self.isTurnFinished = false
                    self.isGameStarted = true
                }
            case "sys_end_turn":
                if let winnerID = UUID(uuidString: msg.payload) {
                    self.lastWinnerName = playersInLobby.first(where: { $0.id == winnerID })?.userName ?? "Кто-то"
                    self.lastGuessedWord = self.currentWordToExplain
                    self.isTurnFinished = true
                }
            case "sys_game_over":
                self.isGameOver = true
            case "chat":
                if isMyTurnToExplain && msg.player.id != self.myPlayerID {
                    if normalize(msg.payload) == normalize(currentWordToExplain) {
                        sendSystemMessage(type: "sys_end_turn", payload: msg.player.id.uuidString)
                    }
                }
            default: break
            }
        }
    }
    
    var displayMessages: [MessageDTO] {
        messages.filter { $0.messageType == "chat" }.sorted(by: { ($0.createdAt ?? "") < ($1.createdAt ?? "") })
    }
    
    private func normalize(_ text: String) -> String {
        return text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().replacingOccurrences(of: "ё", with: "е")
    }
    
    func leaveGame() {
        pollingTimer?.invalidate()
        currentGameID = nil
        isGameStarted = false
    }
}
