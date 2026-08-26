import SwiftUI

/// Корневой экран: список кейсов практики.
/// Переходы сделаны кнопками с navigationDestination, а не NavigationLink —
/// иначе список сам дорисовывает шеврон справа.
struct PracticeMenuView: View {

    private enum PracticeCase: Hashable {
        case emoji
        case cardIssue
    }

    @State private var path: [PracticeCase] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                row("Кейс с эмодзи", to: .emoji)
                row("Выпуск новой карты", to: .cardIssue)
            }
            .navigationTitle("Практика")
            .navigationDestination(for: PracticeCase.self) { item in
                switch item {
                case .emoji:
                    ContentView()
                case .cardIssue:
                    CardIssueView()
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func row(_ title: String, to destination: PracticeCase) -> some View {
        Button {
            path.append(destination)
        } label: {
            Text(title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Кейс ещё не собран — пока пустой экран под будущую работу.
struct CardIssueView: View {
    var body: some View {
        Color.black
            .ignoresSafeArea()
    }
}

#Preview {
    PracticeMenuView()
}
