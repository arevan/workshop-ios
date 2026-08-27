//
//  EmojiPickerField.swift
//  workshop_ios
//

import SwiftUI
import UIKit

/// Поле, у которого режим ввода принудительно переключён на эмодзи.
/// Системная панель показывается как есть — с поиском, сеткой и категориями.
final class EmojiTextField: UITextField {

    override var textInputContextIdentifier: String? { "" }

    override var textInputMode: UITextInputMode? {
        UITextInputMode.activeInputModes.first { $0.primaryLanguage == "emoji" }
    }
}

/// Невидимое поле: нужно только чтобы открыть системную клавиатуру эмодзи
/// и забрать выбранный символ.
struct EmojiPickerField: UIViewRepresentable {

    @Binding var isActive: Bool
    var onPick: (String) -> Void

    func makeUIView(context: Context) -> EmojiTextField {
        let field = EmojiTextField()
        field.keyboardAppearance = .dark
        field.tintColor = .clear
        field.delegate = context.coordinator
        return field
    }

    func updateUIView(_ field: EmojiTextField, context: Context) {
        context.coordinator.parent = self

        guard isActive else {
            context.coordinator.justPicked = false
            if field.isFirstResponder { field.resignFirstResponder() }
            return
        }
        // После выбора клавиатура закрывается. Если сюда ещё раз придёт
        // устаревшее isActive == true, панель не должна открыться снова.
        if !field.isFirstResponder, !context.coordinator.justPicked {
            field.becomeFirstResponder()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, UITextFieldDelegate {

        var parent: EmojiPickerField
        var justPicked = false

        init(parent: EmojiPickerField) {
            self.parent = parent
        }

        func textField(
            _ textField: UITextField,
            shouldChangeCharactersIn range: NSRange,
            replacementString string: String
        ) -> Bool {
            // Пустая строка — это стирание, символа в ней нет.
            guard let picked = string.first.map(String.init) else { return false }
            justPicked = true
            parent.onPick(picked)
            parent.isActive = false
            textField.resignFirstResponder()
            return false
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            parent.isActive = false
        }
    }
}
