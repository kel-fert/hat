import SwiftUI
import Combine

class GameViewModel: ObservableObject {
    
    // MARK: - Настройки игры
    @Published var players: [Player] = [
        Player(name: "Игрок 1"),
        Player(name: "Игрок 2"),
        Player(name: "Игрок 3")
    ]
    @Published var roundDuration: Int = 60
    @Published var totalWordsInGame: Int = 30 // Сколько слов берем в шляпу
    
    // MARK: - Словари
    @Published var availableDictionaries: [WordDictionary] = []
    @Published var selectedDictionaryID: UUID?
    
    // Ключ для сохранения в память телефона
    private let dictionariesKey = "saved_custom_dictionaries"
    
    // MARK: - Игровые данные (Состояние сессии)
    @Published var wordsInHat: [Word] = [] // Общая "Шляпа"
    @Published var currentTurnWords: [TurnWord] = [] // Слова, вытянутые за текущие 60 сек
    
    // Кто сейчас ходит
    @Published var currentPlayerIndex: Int = 0
    
    @Published var timeLeft: Int = 60
    private var timer: Timer?
    
    // Вычисляемое свойство для получения текущего игрока
    var activePlayer: Player {
        if players.indices.contains(currentPlayerIndex) {
            return players[currentPlayerIndex]
        }
        return Player(name: "Неизвестный игрок")
    }
    
    init() {
        loadDefaultDictionary()
        loadCustomDictionaries() // <-- Загружаем кастомные словари при старте
    }
    
    // MARK: - Логика словарей
    private func loadDefaultDictionary() {
        var words: [Word] = []
        if let filepath = Bundle.main.path(forResource: "DefaultWords", ofType: "txt") {
            do {
                let contents = try String(contentsOfFile: filepath)
                let lines = contents.components(separatedBy: .newlines)
                words = lines.compactMap { line in
                    let trimmed = line.trimmingCharacters(in: .whitespaces)
                    return trimmed.isEmpty ? nil : Word(text: trimmed)
                }
            } catch {
                print("Ошибка чтения")
            }
        }
        if words.isEmpty {
            words = (1...100).map { Word(text: "Слово \($0)") }
        }
        
        let defaultDict = WordDictionary(name: "Стандартный словарь", words: words)
        availableDictionaries.append(defaultDict)
        selectedDictionaryID = defaultDict.id
    }
    
    // MARK: - Сохранение и Загрузка (UserDefaults)
    
    private func saveCustomDictionaries() {
        // Сохраняем все словари, кроме стандартного, чтобы он не дублировался
        let customDicts = availableDictionaries.filter { $0.name != "Стандартный словарь" }
        if let encodedData = try? JSONEncoder().encode(customDicts) {
            UserDefaults.standard.set(encodedData, forKey: dictionariesKey)
        }
    }
    
    private func loadCustomDictionaries() {
        if let savedData = UserDefaults.standard.data(forKey: dictionariesKey),
           let decodedDicts = try? JSONDecoder().decode([WordDictionary].self, from: savedData) {
            // Добавляем сохраненные словари к списку
            availableDictionaries.append(contentsOf: decodedDicts)
        }
    }
    
    // MARK: - Импорт внешних словарей
        
    func parseWordsFromFile(url: URL) -> [Word]? {
        do {
            let data = try Data(contentsOf: url)
            if let contents = String(data: data, encoding: .utf8) {
                let lines = contents.components(separatedBy: .newlines)
                let words = lines.compactMap { line -> Word? in
                    let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                    return trimmed.isEmpty ? nil : Word(text: trimmed)
                }
                return words.isEmpty ? nil : words
            }
        } catch {
            print("Ошибка при чтении файла: \(error.localizedDescription)")
        }
        return nil
    }
        
    func addNewCustomDictionary(name: String, words: [Word]) {
        let newDict = WordDictionary(name: name, words: words)
        availableDictionaries.append(newDict)
        selectedDictionaryID = newDict.id // Сразу выбираем загруженный словарь
        
        saveCustomDictionaries() // <-- Сохраняем в память сразу после добавления
    }
    
    // MARK: - Управление игроками (Для настроек)
    func addPlayer() {
        players.append(Player(name: "Игрок \(players.count + 1)"))
    }
    
    func removePlayer(at offsets: IndexSet) {
        players.remove(atOffsets: offsets)
    }
    
    func movePlayer(from source: IndexSet, to destination: Int) {
        players.move(fromOffsets: source, toOffset: destination)
    }
    
    // MARK: - Жизненный цикл игры
    
    // 1. Подготовка Шляпы при нажатии "Начать игру"
    func prepareGame() {
        guard let id = selectedDictionaryID,
              let dict = availableDictionaries.first(where: { $0.id == id }) else { return }
        
        // Сброс очков у всех игроков
        for i in 0..<players.count {
            players[i].score = 0
        }
        
        // Берем случайные слова из выбранного словаря
        var shuffledDict = dict.words.shuffled()
        let countToTake = min(totalWordsInGame, shuffledDict.count)
        wordsInHat = Array(shuffledDict.prefix(countToTake))
        
        currentPlayerIndex = 0
    }
    
    // 2. Начало хода (Когда нажали "Поехали!")
    func startTurn() {
        currentTurnWords = [] // Очищаем стол от слов прошлого игрока
        wordsInHat.shuffle()  // Перемешиваем шляпу
        timeLeft = roundDuration
        timer?.invalidate()
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.timerTick()
        }
    }
    
    func timerTick() {
        if timeLeft > 0 {
            timeLeft -= 1
        } else {
            endTurnEarly() // Время вышло
        }
    }
    
    // 3. Действия со словами во время игры
    func wordGuessed() { processWord(isGuessed: true) }
    func wordSkipped() { processWord(isGuessed: false) }
    
    private func processWord(isGuessed: Bool) {
        guard !wordsInHat.isEmpty else { return }
        
        let word = wordsInHat.removeFirst()
        currentTurnWords.append(TurnWord(word: word, isGuessed: isGuessed))
        
        if wordsInHat.isEmpty { endTurnEarly() }
    }
    
    // 4. Досрочное завершение хода
    func endTurnEarly() {
        timer?.invalidate()
    }
    
    // 5. Сохранение результатов хода (Вызывается с экрана Ревью)
    func finalizeTurn() {
        // Защита от вылета, если массив игроков пуст
        guard players.indices.contains(currentPlayerIndex) else { return }
        
        for turnWord in currentTurnWords {
            if turnWord.isGuessed {
                // Плюс очко текущему игроку
                players[currentPlayerIndex].score += 1
            } else {
                // Возвращаем в шляпу
                wordsInHat.append(turnWord.word)
            }
        }
        
        // Передаем ход следующему игроку по кругу
        currentPlayerIndex = (currentPlayerIndex + 1) % players.count
    }
}
