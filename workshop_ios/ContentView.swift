import SwiftUI
import SpriteKit

struct ContentView: View {

    /// Стартовый размер задан явно: сцена с нулевым размером ничего не спавнит.
    /// scaleMode = .resizeFill подгонит её под реальный экран.
    @State private var scene: ClownScene = {
        let scene = ClownScene(size: CGSize(width: 400, height: 900))
        scene.scaleMode = .resizeFill
        return scene
    }()

    @State private var spawnTimer: Timer?
    @State private var isPickingEmoji = false
    @State private var emoji = "🤡"

    var body: some View {
        SpriteView(scene: scene)
            .ignoresSafeArea()
            .overlay(alignment: .topLeading) {
                GlassEffectContainer(spacing: 10) {
                    HStack(spacing: 10) {
                    Button("Reset") { scene.reset() }
                        .buttonStyle(PillButtonStyle())

                    Text("Spawn")
                        .pillLook()
                        .contentShape(Capsule())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { _ in startSpawning() }
                                .onEnded { _ in stopSpawning() }
                        )

                    Button("Settings") { isPickingEmoji = true }
                        .buttonStyle(PillButtonStyle())
                        .background {
                            // Скрытое поле рядом с кнопкой — оно и поднимает панель.
                            EmojiKeyboardField(isPresented: $isPickingEmoji) { picked in
                                emoji = picked
                            }
                            .frame(width: 1, height: 1)
                            .allowsHitTesting(false)
                            .opacity(0.01)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .onChange(of: emoji) { _, newValue in
                scene.setEmoji(newValue)
            }
    }

    private func startSpawning() {
        guard spawnTimer == nil else { return }
        scene.spawn()
        spawnTimer = Timer.scheduledTimer(withTimeInterval: 0.04, repeats: true) { _ in
            scene.spawn()
        }
    }

    private func stopSpawning() {
        spawnTimer?.invalidate()
        spawnTimer = nil
    }
}

// MARK: - Кнопки

private extension View {
    func pillLook() -> some View {
        self
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .glassEffect(.clear, in: .capsule)
    }
}

private struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .pillLook()
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

#Preview {
    ContentView()
}
