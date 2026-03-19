import SwiftUI

struct OnlineTurnResultView: View {
    @ObservedObject var viewModel: OnlineGameViewModel
    @Binding var path: [Route]
    
    var body: some View {
        VStack(spacing: 30) {
            Text("Слово угадано!")
                .font(.largeTitle)
                .bold()
                .foregroundColor(.green)
            
            Text(viewModel.lastGuessedWord)
                .font(.system(size: 50, weight: .black))
            
            Text("Победитель раунда:\n\(viewModel.lastWinnerName)")
                .font(.title2)
                .multilineTextAlignment(.center)
                .foregroundColor(.gray)
            
            Spacer().frame(height: 50)
            
            // Управление переходом только у Хоста
            if viewModel.isHost {
                Button(action: {
                    viewModel.startNextTurn()
                }) {
                    FramedTextView(text: "СЛЕДУЮЩИЙ ХОД", fontSize: 24)
                }
            } else {
                Text("Хост выбирает следующее слово...")
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .navigationBarBackButtonHidden(true)
        // Как только Хост запускает новый ход, гостей перекидывает обратно в чат
        .onChange(of: viewModel.isTurnFinished) { isFinished in
            if !isFinished {
                path.removeLast()
            }
        }
    }
}
