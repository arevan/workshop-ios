import CoreMotion
import SpriteKit
import UIKit

/// Физическая песочница: клоуны падают сверху, сталкиваются и накапливаются внизу.
final class ClownScene: SKScene, SKPhysicsContactDelegate {

    private static let clownCategory: UInt32 = 0x1 << 0
    private static let wallCategory: UInt32 = 0x1 << 1

    private let popHaptic = UIImpactFeedbackGenerator(style: .light)
    private let wallHaptic = UIImpactFeedbackGenerator(style: .soft)
    private var lastWallHaptic: TimeInterval = 0

    private let maxBodies = 90
    private var clowns: [SKNode] = []
    private var emoji = "🤡"
    private lazy var clownTexture: SKTexture = ClownScene.makeTexture(for: emoji)
    private lazy var puffTexture: SKTexture = ClownScene.makePuffTexture()
    private let motionManager = CMMotionManager()
    private var fingerNode: SKNode?

    /// Доля текстуры, занятая видимым лицом эмодзи. Остальное — прозрачные поля.
    private static let faceRatio: CGFloat = 0.70

    override func didMove(to view: SKView) {
        isUserInteractionEnabled = true
        backgroundColor = .black
        physicsWorld.gravity = CGVector(dx: 0, dy: -9.8)
        physicsWorld.contactDelegate = self
        popHaptic.prepare()
        wallHaptic.prepare()
        rebuildWalls()
        startTrackingTilt()
    }

    override func willMove(from view: SKView) {
        motionManager.stopAccelerometerUpdates()
    }

    /// Гравитация идёт за реальным наклоном устройства.
    /// В симуляторе акселерометра нет — тогда остаётся обычное «вниз по экрану».
    private func startTrackingTilt() {
        guard motionManager.isAccelerometerAvailable else { return }
        motionManager.accelerometerUpdateInterval = 1.0 / 60.0
        motionManager.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let self, let acceleration = data?.acceleration else { return }
            self.physicsWorld.gravity = CGVector(dx: acceleration.x * 9.8,
                                                 dy: acceleration.y * 9.8)
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        rebuildWalls()
    }

    /// Замкнутая коробка со всех четырёх сторон. Верх тоже закрыт: клоуны рождаются
    /// внутри сцены, а при наклоне телефона открытый верх стал бы дырой,
    /// через которую высыпается вся куча.
    private func rebuildWalls() {
        guard size.width > 0, size.height > 0 else { return }
        let walls = SKPhysicsBody(edgeLoopFrom: CGRect(origin: .zero, size: size))
        walls.friction = 0.4
        walls.restitution = 0.1
        walls.categoryBitMask = ClownScene.wallCategory
        physicsBody = walls
    }

    // MARK: - Кнопки

    func spawn(count: Int = 2) {
        guard size.width > 0 else { return }
        for _ in 0..<count {
            // На пределе освобождаем место: самый старый исчезает, новый падает
            // сверху. Так количество держится, но нажатие всегда даёт отклик.
            // Лопается случайный, а не самый старый: старый лежит на дне кучи,
            // и облачко под завалом не видно — а нажатие должно давать отклик.
            if clowns.count >= maxBodies {
                pop(clowns.remove(at: Int.random(in: 0..<clowns.count)))
            }
            // Видимый диаметр лица. Снят с эталонного видео: там непрерывный ряд
            // размеров (замеры: 28, 30, 35, 37, 45, 45, 54, 54, 68, 72 pt),
            // а не две ступени.
            let face: CGFloat = .random(in: 28...72)

            // Спрайт крупнее лица: у эмодзи на холсте есть прозрачные поля.
            let side = face / ClownScene.faceRatio

            let clown = SKSpriteNode(texture: clownTexture,
                                     size: CGSize(width: side, height: side))
            clown.position = CGPoint(x: .random(in: side...(size.width - side)),
                                     y: size.height - side)
            clown.zRotation = .random(in: 0...(.pi * 2))

            // Круг по видимому лицу, а не по спрайту, иначе клоуны
            // сталкиваются прозрачными полями и висят с зазорами.
            let body = SKPhysicsBody(circleOfRadius: face * 0.5)
            body.restitution = 0.2
            body.friction = 0.4
            body.linearDamping = 0.1
            body.angularDamping = 0.1
            body.allowsRotation = true
            // Под давлением кучи тела продавливаются сквозь тонкую стенку.
            body.usesPreciseCollisionDetection = true
            body.categoryBitMask = ClownScene.clownCategory
            body.contactTestBitMask = ClownScene.wallCategory
            clown.physicsBody = body

            addChild(clown)
            clowns.append(clown)
        }
    }

    /// Кто всё же продавился сквозь стенку — вправляется обратно в ближайшую
    /// точку внутри сцены. Возвращать наверх нельзя: тело пролетает через весь
    /// экран и читается как самопроизвольно заспавнившееся.
    override func update(_ currentTime: TimeInterval) {
        guard size.width > 0, size.height > 0 else { return }
        let inset: CGFloat = 60

        for clown in clowns {
            let position = clown.position
            let escaped = position.x < 0 || position.x > size.width
                || position.y < 0 || position.y > size.height
            guard escaped else { continue }

            clown.position = CGPoint(
                x: min(max(position.x, inset), max(inset, size.width - inset)),
                y: min(max(position.y, inset), max(inset, size.height - inset))
            )
            clown.physicsBody?.velocity = .zero
            clown.physicsBody?.angularVelocity = 0
        }
    }

    // MARK: - Палец

    /// Два разных жеста: тап лопает клоуна, ведение — расталкивает массу.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        popClown(at: point)

        // Невидимое неподвижное тело едет за пальцем и раздвигает клоунов.
        let finger = SKNode()
        finger.position = point
        let body = SKPhysicsBody(circleOfRadius: 45)
        body.isDynamic = false
        finger.physicsBody = body
        addChild(finger)
        fingerNode = finger
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        // При ведении не лопаем: клоуны только расступаются.
        fingerNode?.position = point
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        releaseFinger()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        releaseFinger()
    }

    private func releaseFinger() {
        fingerNode?.removeFromParent()
        fingerNode = nil
    }

    /// Лопает клоуна под пальцем. Попадание считается по видимому лицу,
    /// а не по прямоугольнику спрайта: у эмодзи прозрачные поля, и по ним
    /// клоун лопался бы от тапа по пустому месту рядом.
    private func popClown(at point: CGPoint) {
        // lastIndex — верхний из наложившихся: он же нарисован поверх остальных.
        guard let index = clowns.lastIndex(where: { node in
            guard let sprite = node as? SKSpriteNode else { return false }
            let radius = sprite.size.width * ClownScene.faceRatio / 2
            return hypot(point.x - sprite.position.x,
                         point.y - sprite.position.y) <= radius
        }) else { return }

        pop(clowns.remove(at: index))
    }

    /// Клоун лопается: сам чуть раздувается и гаснет, вокруг разлетается
    /// облачко частиц. Живёт около 0.2 секунды — как в оригинале.
    /// Один эффект на всё: и на вытеснение по пределу, и на тап по клоуну.
    func pop(_ clown: SKNode) {
        popHaptic.impactOccurred(intensity: 0.7)
        popHaptic.prepare()
        let center = clown.position
        let scale = clown.xScale

        clown.physicsBody = nil
        clown.run(.sequence([
            .group([
                .scale(to: scale * 1.3, duration: 0.07),
                .fadeOut(withDuration: 0.14)
            ]),
            .removeFromParent()
        ]))

        for index in 0..<8 {
            let angle = (CGFloat(index) / 8) * .pi * 2
            let puff = SKSpriteNode(texture: puffTexture,
                                    size: CGSize(width: 12, height: 12))
            puff.position = center
            puff.alpha = 0.85
            addChild(puff)

            let distance: CGFloat = .random(in: 26...44)
            let target = CGPoint(x: center.x + cos(angle) * distance,
                                 y: center.y + sin(angle) * distance)
            puff.run(.sequence([
                .group([
                    .move(to: target, duration: 0.22),
                    .scale(to: 0.2, duration: 0.22),
                    .fadeOut(withDuration: 0.22)
                ]),
                .removeFromParent()
            ]))
        }
    }

    /// Смена эмодзи: уже заспавненные убираются, куча набирается заново.
    /// Подменять текстуру на месте нельзя — получается мгновенная подстановка
    /// одного символа другим, без ощущения, что песочница началась заново.
    func setEmoji(_ newEmoji: String) {
        guard newEmoji != emoji else { return }
        emoji = newEmoji
        clownTexture = ClownScene.makeTexture(for: newEmoji)
        reset()
    }

    func reset() {
        clowns.forEach { $0.removeFromParent() }
        clowns.removeAll()
    }


    // MARK: - Тактильный отклик

    /// Удары о стенку идут пачками, поэтому пропускаем слабые и ограничиваем
    /// частоту — иначе при потоке из Spawn телефон уходит в сплошную дрожь.
    func didBegin(_ contact: SKPhysicsContact) {
        let hitWall = contact.bodyA.categoryBitMask == ClownScene.wallCategory
            || contact.bodyB.categoryBitMask == ClownScene.wallCategory
        guard hitWall, contact.collisionImpulse > 8 else { return }

        let now = CACurrentMediaTime()
        guard now - lastWallHaptic > 0.06 else { return }
        lastWallHaptic = now

        wallHaptic.impactOccurred(intensity: 0.35)
        wallHaptic.prepare()
    }

    // MARK: - Текстура

    /// Эмодзи рисуется один раз в текстуру — так все клоуны идут одним проходом отрисовки.
    private static func makeTexture(for emoji: String) -> SKTexture {
        let side: CGFloat = 128
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { _ in
            let text = emoji as NSString
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: side * 0.82)
            ]
            let textSize = text.size(withAttributes: attributes)
            text.draw(at: CGPoint(x: (side - textSize.width) / 2,
                                  y: (side - textSize.height) / 2),
                      withAttributes: attributes)
        }
        return SKTexture(image: image)
    }

    /// Мягкий светлый кружок — частица облачка.
    private static func makePuffTexture() -> SKTexture {
        let side: CGFloat = 32
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { context in
            UIColor(white: 0.96, alpha: 1).setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: side, height: side))
        }
        return SKTexture(image: image)
    }
}
