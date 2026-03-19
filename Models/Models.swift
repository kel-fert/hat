import Foundation

// Модель игрока (с личным счетом)
struct Player: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var score: Int = 0
}

// Модель слова
struct Word: Identifiable, Hashable, Codable {
    let id = UUID()
    var text: String
}

// Модель для слова В ТЕКУЩЕМ ХОДЕ (с переключателем угадал/скипнул)
struct TurnWord: Identifiable {
    let id = UUID()
    var word: Word
    var isGuessed: Bool
}

// Модель словаря
struct WordDictionary: Identifiable, Codable {
    let id = UUID()
    var name: String
    var words: [Word]
}
