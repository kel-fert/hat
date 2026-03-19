import SwiftUI

enum Route: Hashable {
    case setup, dictionary, game, turnReview, currentResults, results
    case localLobby // <-- НОВЫЙ МАРШРУТ ДЛЯ ОФФЛАЙН ЛОББИ
    
    // Маршруты онлайна
    case onlineMenu
    case onlineLobby
    case onlineChat
    case onlineTurnResult
    case onlineFinalResults
}

struct ContentView: View {
    @ObservedObject var viewModel: GameViewModel
    @StateObject var onlineViewModel = OnlineGameViewModel()
    @State private var path = [Route]()
    
    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 30) {
                Text("ШЛЯПА")
                    .font(.system(size: 60, weight: .black))
                
                NavigationLink(value: Route.setup) { FramedTextView(text: "Настройки") }
                NavigationLink(value: Route.dictionary) { FramedTextView(text: "Словари") }
                
                Spacer().frame(height: 50)
                
                Button(action: {
                    viewModel.prepareGame() // Подготавливаем шляпу заранее
                    path.append(.localLobby) // <-- Идем в локальное лобби вместо самой игры
                }) {
                    Text("ЛОКАЛЬНАЯ ИГРА")
                        .frame(width: 280, height: 50)
                        .background(viewModel.players.count < 2 ? Color.gray : Color.blue)
                        .foregroundColor(.white)
                        .font(.system(size: 24, weight: .bold, design: .default))
                        .cornerRadius(10.0)
                }
                .disabled(viewModel.players.count < 2)
                
                Button(action: {
                    path.append(.onlineMenu)
                }) {
                    Text("ИГРА ОНЛАЙН")
                        .frame(width: 280, height: 50)
                        .background(Color.green)
                        .foregroundColor(.white)
                        .font(.system(size: 24, weight: .bold, design: .default))
                        .cornerRadius(10.0)
                }
            }
            .padding()
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .setup: SetupPlayersView(viewModel: viewModel)
                case .dictionary: DictionarySelectionView(viewModel: viewModel)
                case .localLobby: LocalLobbyView(viewModel: viewModel, path: $path) // <-- ДОБАВЛЕНО СЮДА
                case .game: GameView(viewModel: viewModel, path: $path)
                case .turnReview: TurnReviewView(viewModel: viewModel, path: $path)
                case .currentResults: CurrentResultsView(viewModel: viewModel, path: $path)
                case .results: ResultsView(viewModel: viewModel, path: $path)
                
                // Экраны онлайна
                case .onlineMenu: OnlineMenuView(viewModel: onlineViewModel, path: $path)
                case .onlineLobby: OnlineLobbyView(viewModel: onlineViewModel, path: $path)
                case .onlineChat: OnlineChatView(viewModel: onlineViewModel, path: $path)
                case .onlineTurnResult: OnlineTurnResultView(viewModel: onlineViewModel, path: $path)
                case .onlineFinalResults: OnlineFinalResultsView(viewModel: onlineViewModel, path: $path)
                }
            }
        }
    }
}
