import SwiftUI

struct FramedTextView: View {
    var text: String
    var fontSize: CGFloat = 40 // Значение по умолчанию осталось 40
    
    var body: some View {
        Text(text)
            .frame(width: 280, height: 50)
            .background(.blue)
            .foregroundColor(.white)
            // Передаем нашу переменную fontSize вместо жесткой цифры
            .font(.system(size: fontSize, weight: .bold, design: .default))
            .cornerRadius(10.0)
    }
}

#Preview {
    VStack(spacing: 20) {
        // Старый вариант использования (шрифт будет 40)
        FramedTextView(text: "ОБЫЧНЫЙ")
        
        // Новый вариант использования с кастомным размером
        FramedTextView(text: "Длинный текст кнопки", fontSize: 22)
    }
}
