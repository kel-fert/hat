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
            
            Button(action: {
                if viewModel.isGameOver { // <-- Теперь проверяем флаг конца игры
                    path.append(.onlineFinalResults)
                } else {
                    // Пока просто возвращаемся в чат
                    path.removeLast()
                }
            }) {
                FramedTextView(text: viewModel.isGameOver ? "ИТОГИ ИГРЫ" : "СЛЕДУЮЩИЙ ХОД")
            }
        }
        .padding()
        .navigationBarBackButtonHidden(true)
    }
}

// Упрощенное превью, которое больше не вызывает ошибок сборки
#Preview {
    OnlineTurnResultView(viewModel: OnlineGameViewModel(), path: .constant([]))
}
