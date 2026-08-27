//
//  ContentView.swift
//  workshop_ios
//

import SwiftUI
import SpriteKit
import Combine

struct ContentView: View {

    @State private var scene: ClownScene = {
        let scene = ClownScene(size: CGSize(width: 393, height: 852))
        scene.scaleMode = .resizeFill
        return scene
    }()

    @State private var isSpawning = false
    @State private var isPickingEmoji = false

    private let ticker = Timer.publish(every: 0.045, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black
                .ignoresSafeArea()

            SpriteView(scene: scene, preferredFramesPerSecond: 60)
                .ignoresSafeArea()

            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    Button {
                        scene.reset()
                    } label: {
                        Text("Reset").pillLabel()
                    }
                    .buttonStyle(.plain)

                    Text("Spawn")
                        .pillLabel()
                        .contentShape(.capsule)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { _ in
                                    guard !isSpawning else { return }
                                    isSpawning = true
                                    scene.spawn(1)
                                }
                                .onEnded { _ in
                                    isSpawning = false
                                }
                        )

                    Button {
                        isPickingEmoji.toggle()
                    } label: {
                        Text("Settings").pillLabel()
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            EmojiPickerField(isActive: $isPickingEmoji) { symbol in
                scene.changeSymbol(to: symbol)
            }
            .frame(width: 1, height: 1)
            .opacity(0.01)
            .allowsHitTesting(false)
        }
        .onReceive(ticker) { _ in
            guard isSpawning else { return }
            scene.spawn(1)
        }
    }
}

private extension View {
    func pillLabel() -> some View {
        self
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .glassEffect(.clear, in: .capsule)
    }
}

#Preview {
    ContentView()
}
