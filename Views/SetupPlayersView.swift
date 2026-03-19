import SwiftUI

struct SetupPlayersView: View {
    @ObservedObject var viewModel: GameViewModel
    
    var body: some View {
        Form {
            Section(header: Text("Правила игры")) {
                Stepper("Время на ход: \(viewModel.roundDuration) сек", value: $viewModel.roundDuration, in: 10...120, step: 10)
                // Настройка "Слов в шляпе" переехала в словари
            }
            
            Section(header: Text("Игроки")) {
                // ВАЖНО: Мы убрали 'List', теперь ForEach лежит прямо в Section
                ForEach($viewModel.players) { $player in
                    TextField("Имя", text: $player.name)
                        // Отключаем автозамену, чтобы iOS не портила необычные никнеймы
                        .disableAutocorrection(true)
                }
                .onDelete(perform: viewModel.removePlayer)
                .onMove(perform: viewModel.movePlayer)
                
                Button(action: {
                    viewModel.addPlayer()
                }) {
                    HStack {
                        Image(systemName: "person.crop.circle.badge.plus")
                        Text("Добавить игрока")
                    }
                }
            }
        }
        .navigationTitle("Настройки")
        // Кнопка Edit (Править) нужна, чтобы появлялись иконки перемещения (onMove)
        .toolbar { EditButton() }
    }
}

#Preview {
    NavigationStack {
        SetupPlayersView(viewModel: GameViewModel())
    }
}
