import SwiftUI
import UIKit

/// Скрытое поле, поднимающее системную панель эмодзи: поиск, сетка, категории.
/// Свой список собирать не нужно — этот экран уже есть в системе.
struct EmojiKeyboardField: UIViewRepresentable {

    @Binding var isPresented: Bool
    var onPick: (String) -> Void

    func makeUIView(context: Context) -> EmojiOnlyTextField {
        let field = EmojiOnlyTextField()
        field.tintColor = .clear
        field.textColor = .clear
        field.autocorrectionType = .no
        field.keyboardAppearance = .dark
        field.addTarget(context.coordinator,
                        action: #selector(Coordinator.editingChanged(_:)),
                        for: .editingChanged)
        return field
    }

    func updateUIView(_ uiView: EmojiOnlyTextField, context: Context) {
        if isPresented, !uiView.isFirstResponder {
            uiView.becomeFirstResponder()
        } else if !isPresented, uiView.isFirstResponder {
            uiView.resignFirstResponder()
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject {
        let parent: EmojiKeyboardField

        init(_ parent: EmojiKeyboardField) { self.parent = parent }

        @objc func editingChanged(_ field: UITextField) {
            guard let last = field.text?.last else { return }
            field.text = ""
            parent.onPick(String(last))
            parent.isPresented = false
        }
    }
}

/// Заставляет клавиатуру открыться сразу в режиме эмодзи,
/// независимо от того, какой раскладкой пользовались последней.
final class EmojiOnlyTextField: UITextField {
    override var textInputContextIdentifier: String? { "" }

    override var textInputMode: UITextInputMode? {
        UITextInputMode.activeInputModes.first { $0.primaryLanguage == "emoji" } ?? super.textInputMode
    }
}
