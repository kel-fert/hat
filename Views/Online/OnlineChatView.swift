import SwiftUI

struct OnlineChatView: View {
    @ObservedObject var viewModel: OnlineGameViewModel
    @Binding var path: [Route]
    @State private var currentMessage: String = ""
    
    var body: some View {
        VStack {
            // 1. ПАНЕЛЬ СЛОВА
            VStack {
                if viewModel.isMyTurnToExplain {
                    Text("Вы объясняете слово:")
                        .font(.headline)
                        .foregroundColor(.gray)
                    Text(viewModel.currentWordToExplain)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.blue)
                } else {
                    Text("Сейчас объясняет:")
                        .font(.headline)
                        .foregroundColor(.gray)
                    Text(viewModel.explainPlayerName)
                        .font(.title2).bold()
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.blue.opacity(0.1))
            .cornerRadius(15)
            .padding(.horizontal)
            
            // 2. ЧАТ С АВТОСКРОЛЛОМ
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 10) {
                        // Используем отфильтрованные сообщения
                        ForEach(viewModel.displayMessages) { msg in
                            HStack {
                                Text(msg.payload)
                                    .padding(10)
                                    .background(Color.gray.opacity(0.2))
                                    .cornerRadius(10)
                                Spacer()
                            }
                            .padding(.horizontal)
                            .id(msg.id)
                        }
                    }
                    .padding(.top)
                }
                .onChange(of: viewModel.displayMessages.count) { _ in
                    if let lastMessage = viewModel.displayMessages.last {
                        withAnimation { proxy.scrollTo(lastMessage.id, anchor: .bottom) }
                    }
                }
            }
            
            // 3. ПОЛЕ ВВОДА
            HStack {
                TextField(viewModel.isMyTurnToExplain ? "Напишите подсказку..." : "Ваш вариант...", text: $currentMessage)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .submitLabel(.send)
                    .onSubmit { sendMessage() }
                
                Button(action: { sendMessage() }) {
                    Image(systemName: "paperplane.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }
            .padding()
        }
        .navigationTitle("Игра")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        // Если кто-то угадал, переходим на экран результатов
        .onChange(of: viewModel.isTurnFinished) { isFinished in
            if isFinished && path.last != .onlineTurnResult {
                path.append(.onlineTurnResult)
            }
        }
        // Если игра кончилась (слова кончились)
        .onChange(of: viewModel.isGameOver) { isOver in
            if isOver && path.last != .onlineFinalResults {
                path.append(.onlineFinalResults)
            }
        }
    }
    
    private func sendMessage() {
        if !currentMessage.trimmingCharacters(in: .whitespaces).isEmpty {
            viewModel.sendChatMessage(currentMessage)
            currentMessage = ""
        }
    }
}
