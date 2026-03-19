import SwiftUI

struct LocalLobbyView: View {
    @ObservedObject var viewModel: GameViewModel
    @Binding var path: [Route]
    
    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 10) {
                Text("Слов в шляпе: \(viewModel.wordsInHat.count)")
                    .font(.title2)
                    .foregroundColor(.gray)
                Text("Всего игроков: \(viewModel.players.count)")
                    .font(.title2)
                    .foregroundColor(.gray)
            }
            .padding()
            
            List(viewModel.players) { player in
                HStack {
                    Image(systemName: "person.fill")
                        .foregroundColor(.blue)
                    Text(player.name)
                        .font(.headline)
                }
            }
            
            Spacer()
            
            // КНОПКА СТАРТА
            Button(action: {
                path.append(.game) // Переходим непосредственно к ходу
            }) {
                FramedTextView(text: "Начать")
            }
            .padding(.bottom, 40) // Немного увеличили отступ снизу для красоты
        }
        // Добавляем аккуратный заголовок, рядом с которым появится стрелочка "Назад"
        .navigationTitle("Лобби")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    let mock = GameViewModel()
    mock.prepareGame()
    return LocalLobbyView(viewModel: mock, path: .constant([]))
}
