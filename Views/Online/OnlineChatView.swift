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
                    Text("Объясни слово:")
                        .font(.headline)
                        .foregroundColor(.gray)
                    Text(viewModel.currentWordToExplain)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.blue)
                } else {
                    Text("Кто-то объясняет слово...")
                        .font(.headline)
                        .foregroundColor(.gray)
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
                        ForEach(viewModel.messages) { msg in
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
                .onChange(of: viewModel.messages.count) { _ in
                    if let lastMessage = viewModel.messages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }
            
            // 3. ПОЛЕ ВВОДА
            HStack {
                TextField(viewModel.isMyTurnToExplain ? "Напишите подсказку..." : "Ваш вариант...", text: $currentMessage)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .submitLabel(.send)
                    .onSubmit {
                        sendMessage()
                    }
                
                Button(action: {
                    sendMessage()
                }) {
                    Image(systemName: "paperplane.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }
            .padding()
        }
        .navigationTitle("Чат")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .onChange(of: viewModel.isTurnFinished) { isFinished in
            if isFinished {
                path.append(.onlineTurnResult)
            }
        }
    }
    
    private func sendMessage() {
        if !currentMessage.trimmingCharacters(in: .whitespaces).isEmpty {
            viewModel.sendMessage(currentMessage)
            currentMessage = ""
        }
    }
}

// ОБНОВЛЕННОЕ ПРЕВЬЮ
#Preview {
    let mock = OnlineGameViewModel()
    mock.isMyTurnToExplain = true
    mock.currentWordToExplain = "Ёлка"
    
    return NavigationStack {
        OnlineChatView(viewModel: mock, path: .constant([]))
    }
    // Заставляем превью использовать русскую локаль
    .environment(\.locale, Locale(identifier: "ru"))
}
