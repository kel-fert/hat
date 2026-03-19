import SwiftUI

struct OnlineFinalResultsView: View {
    @ObservedObject var viewModel: OnlineGameViewModel
    @Binding var path: [Route]
    
    var body: some View {
        VStack {
            Text("Конец игры!")
                .font(.largeTitle).bold()
                .padding()
            
            List {
                // Перебираем наш новый массив очков
                ForEach(viewModel.finalScores, id: \.name) { player in
                    HStack {
                        Text(player.name)
                            .font(.headline)
                        Spacer()
                        Text("\(player.score) очков")
                            .bold()
                            .foregroundColor(.blue)
                    }
                    .padding(.vertical, 5)
                }
            }
            
            Button(action: {
                viewModel.leaveGame() // ИСПРАВЛЕНИЕ: Теперь мы реально стираем игру из памяти!
                path.removeAll() // Сбрасываем стек навигации и выходим в главное меню
            }) {
                FramedTextView(text: "В ГЛАВНОЕ МЕНЮ")
            }
            .padding()
        }
        .navigationBarBackButtonHidden(true)
    }
}

// Упрощенное превью
#Preview {
    OnlineFinalResultsView(viewModel: OnlineGameViewModel(), path: .constant([]))
}
