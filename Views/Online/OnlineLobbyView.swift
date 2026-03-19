import SwiftUI

struct OnlineLobbyView: View {
    @ObservedObject var viewModel: OnlineGameViewModel
    @Binding var path: [Route]
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Комната ожидания")
                .font(.largeTitle).bold()
            
            VStack {
                Text("Код для приглашения:")
                    .foregroundColor(.gray)
                Text(viewModel.joinCode)
                    .font(.system(size: 50, weight: .black))
                    .foregroundColor(.blue)
            }
            .padding()
            
            Text("Игроки в комнате:")
                .font(.headline)
            
            List(viewModel.playersInLobby) { player in
                HStack {
                    Image(systemName: "person.fill").foregroundColor(.green)
                    Text(player.name)
                        .font(.title3)
                }
            }
            
            // Пока что любой может нажать старт, потом ограничим только для Хоста
            Button(action: {
                viewModel.startPollingChat() // Переключаем таймер на чат
                path.append(.onlineChat)
            }) {
                FramedTextView(text: "НАЧАТЬ ИГРУ")
            }
            .padding()
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Выйти") {
                    viewModel.leaveGame()
                    path.removeLast()
                }
            }
        }
    }
}
