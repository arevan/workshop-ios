//
//  ClownScene.swift
//  workshop_ios
//

import SpriteKit
import UIKit
import CoreMotion

/// Эмодзи отрисовывается в текстуру один раз на символ и переиспользуется
/// всеми телами. Холст обрезан по прямоугольнику непрозрачных пикселей,
/// поэтому размер текстуры равен видимой части символа — от неё считается
/// и спрайт, и круг.
enum EmojiTexture {

    struct Rendered {
        let texture: SKTexture
        /// Сторона квадрата видимой части в пикселях текстуры.
        let visibleSide: CGFloat
    }

    private static var cache: [String: Rendered] = [:]

    static func rendered(_ symbol: String) -> Rendered {
        if let cached = cache[symbol] { return cached }
        let texture = render(symbol)
        let result = Rendered(
            texture: texture,
            visibleSide: max(texture.size().width, texture.size().height)
        )
        cache[symbol] = result
        return result
    }

    private static func render(_ symbol: String) -> SKTexture {
        let canvas = 384
        let font = UIFont.systemFont(ofSize: 240)
        let string = NSAttributedString(string: symbol, attributes: [.font: font])

        guard let context = CGContext(
            data: nil,
            width: canvas,
            height: canvas,
            bitsPerComponent: 8,
            bytesPerRow: canvas * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return SKTexture()
        }

        // Переворачиваем в координаты UIKit, чтобы рисовать текст.
        context.translateBy(x: 0, y: CGFloat(canvas))
        context.scaleBy(x: 1, y: -1)
        UIGraphicsPushContext(context)
        let bounds = string.size()
        string.draw(at: CGPoint(
            x: (CGFloat(canvas) - bounds.width) / 2,
            y: (CGFloat(canvas) - bounds.height) / 2
        ))
        UIGraphicsPopContext()

        guard let image = context.makeImage(), let raw = context.data else { return SKTexture() }

        // Ищем прямоугольник непрозрачных пикселей — это видимая часть символа.
        let pixels = raw.bindMemory(to: UInt8.self, capacity: canvas * canvas * 4)
        var minX = canvas, minY = canvas, maxX = -1, maxY = -1
        for y in 0..<canvas {
            for x in 0..<canvas where pixels[(y * canvas + x) * 4 + 3] > 10 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
        guard maxX >= minX, maxY >= minY else { return SKTexture(cgImage: image) }

        let visible = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
        guard let cropped = image.cropping(to: visible) else { return SKTexture(cgImage: image) }
        return SKTexture(cgImage: cropped)
    }
}

final class ClownScene: SKScene, SKPhysicsContactDelegate {

    private let maxBodies = 90
    private let bodyName = "clown"
    private let refillKey = "refill"

    /// Символ тел песочницы и его отрисованная текстура.
    private var symbol = "\u{1F921}"
    private lazy var current = EmojiTexture.rendered(symbol)

    /// Сила тяжести и направление «вниз по экрану» — запасной вариант,
    /// если наклон устройства прочитать неоткуда.
    private let gravityStrength: CGFloat = 9.8
    private let screenDown = CGVector(dx: 0, dy: -1)

    private let motionManager = CMMotionManager()

    private let wallCategory: UInt32 = 1 << 0
    private let clownCategory: UInt32 = 1 << 1
    private let fingerCategory: UInt32 = 1 << 2

    /// Щелчок при лопании и заметно более слабый отклик на удар о стенку.
    private let popHaptics = UIImpactFeedbackGenerator(style: .rigid)
    private let wallHaptics = UIImpactFeedbackGenerator(style: .soft)
    private let wallHapticIntensity: CGFloat = 0.35
    /// Удары идут пачками: отклик не чаще этого интервала и только
    /// если удар достаточно сильный.
    private let wallHapticInterval: CFTimeInterval = 0.06
    private let wallHapticImpulse: CGFloat = 26
    private var lastWallHaptic: CFTimeInterval = 0

    /// Невидимое тело, расталкивающее кучу под ведомым пальцем.
    private let fingerRadius: CGFloat = 45
    private let dragThreshold: CGFloat = 10
    private var fingerNode: SKNode?
    private var trackedTouch: UITouch?
    private var touchOrigin: CGPoint = .zero
    private var isDragging = false

    private var clowns: [SKSpriteNode] {
        children.compactMap { $0 as? SKSpriteNode }.filter { $0.name == bodyName }
    }

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = .black
        anchorPoint = .zero
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        scaleMode = .resizeFill
        backgroundColor = .black
        anchorPoint = .zero
    }

    override func didMove(to view: SKView) {
        physicsWorld.gravity = CGVector(
            dx: screenDown.dx * gravityStrength,
            dy: screenDown.dy * gravityStrength
        )
        physicsWorld.contactDelegate = self
        popHaptics.prepare()
        wallHaptics.prepare()
        startMotionUpdates()
        rebuildWalls()
    }

    override func willMove(from view: SKView) {
        motionManager.stopDeviceMotionUpdates()
        motionManager.stopAccelerometerUpdates()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        rebuildWalls()
    }

    // MARK: - Наклон устройства

    private func startMotionUpdates() {
        motionManager.deviceMotionUpdateInterval = 1.0 / 60
        motionManager.accelerometerUpdateInterval = 1.0 / 60

        if motionManager.isDeviceMotionAvailable {
            motionManager.startDeviceMotionUpdates()
        } else if motionManager.isAccelerometerAvailable {
            motionManager.startAccelerometerUpdates()
        }
        // Если ни того, ни другого нет, гравитация остаётся вниз по экрану.
    }

    /// Направление силы тяжести в осях устройства. Интерфейс закреплён
    /// в портрете, поэтому оси устройства совпадают с осями сцены:
    /// x вправо, y вверх. Возвращает nil, если наклон прочитать нечем.
    private func tiltDirection() -> CGVector? {
        if let gravity = motionManager.deviceMotion?.gravity {
            return CGVector(dx: gravity.x, dy: gravity.y)
        }
        if let acceleration = motionManager.accelerometerData?.acceleration {
            return CGVector(dx: acceleration.x, dy: acceleration.y)
        }
        return nil
    }

    private func updateGravity() {
        let direction = tiltDirection() ?? screenDown
        let target = CGVector(
            dx: direction.dx * gravityStrength,
            dy: direction.dy * gravityStrength
        )
        // Сглаживаем, чтобы дрожание руки не дёргало кучу.
        let current = physicsWorld.gravity
        let smoothing: CGFloat = 0.2
        physicsWorld.gravity = CGVector(
            dx: current.dx + (target.dx - current.dx) * smoothing,
            dy: current.dy + (target.dy - current.dy) * smoothing
        )
    }

    /// Замкнутые стенки со всех четырёх сторон, включая верх.
    private func rebuildWalls() {
        guard size.width > 0, size.height > 0 else { return }
        let walls = SKPhysicsBody(edgeLoopFrom: CGRect(origin: .zero, size: size))
        walls.friction = 0.3
        walls.restitution = 0.05
        walls.categoryBitMask = wallCategory
        physicsBody = walls
    }

    // MARK: - Тела

    func spawn(_ count: Int = 1) {
        for _ in 0..<count {
            if clowns.count >= maxBodies, let victim = clowns.randomElement() {
                pop(victim)
            }
            addClown()
        }
    }

    func reset() {
        removeAction(forKey: refillKey)
        for node in clowns { node.removeFromParent() }
    }

    /// Новый символ — новые тела. Подменять текстуру у существующих нельзя:
    /// получилась бы мгновенная подстановка одного символа другим, поэтому
    /// куча убирается и набирается заново, столько же тел.
    func changeSymbol(to newSymbol: String) {
        symbol = newSymbol
        current = EmojiTexture.rendered(newSymbol)

        let previous = clowns.count
        reset()
        guard previous > 0 else { return }
        run(
            .repeat(
                .sequence([
                    .run { [weak self] in self?.addClown() },
                    .wait(forDuration: 0.045)
                ]),
                count: previous
            ),
            withKey: refillKey
        )
    }

    private func addClown() {
        guard size.width > 0, size.height > 0 else { return }

        // Непрерывный разброс видимого диаметра.
        let diameter = CGFloat.random(in: 28...72)
        let texture = current.texture
        let scale = diameter / current.visibleSide

        let node = SKSpriteNode(texture: texture)
        node.name = bodyName
        node.size = CGSize(
            width: texture.size().width * scale,
            height: texture.size().height * scale
        )

        let radius = diameter / 2
        // Новые тела появляются внутри сцены, чуть ниже верхнего края.
        node.position = CGPoint(
            x: CGFloat.random(in: (radius + 2)...(size.width - radius - 2)),
            y: size.height - radius - CGFloat.random(in: 4...28)
        )
        node.zRotation = CGFloat.random(in: 0...(.pi * 2))

        let body = SKPhysicsBody(circleOfRadius: radius)
        body.restitution = 0.12
        body.friction = 0.45
        body.linearDamping = 0.12
        body.angularDamping = 0.2
        body.allowsRotation = true
        body.usesPreciseCollisionDetection = true
        body.categoryBitMask = clownCategory
        // Отклик нужен только на удары о стенку, поэтому о них и сообщаем.
        body.contactTestBitMask = wallCategory
        body.velocity = CGVector(dx: CGFloat.random(in: -40...40), dy: -CGFloat.random(in: 0...60))
        body.angularVelocity = CGFloat.random(in: -3...3)
        node.physicsBody = body

        addChild(node)
    }

    // MARK: - Лопание

    func pop(_ node: SKSpriteNode) {
        guard node.parent != nil, node.name == bodyName else { return }
        node.name = nil
        node.physicsBody = nil

        popHaptics.impactOccurred()
        popHaptics.prepare()

        let center = node.position
        node.run(.sequence([
            .group([
                .scale(by: 1.3, duration: 0.14),
                .fadeOut(withDuration: 0.14)
            ]),
            .removeFromParent()
        ]))

        for index in 0..<8 {
            let angle = CGFloat(index) / 8 * .pi * 2
            let distance = CGFloat.random(in: 26...44)
            let spark = SKShapeNode(circleOfRadius: 6)
            spark.fillColor = SKColor(white: 1.0, alpha: 0.92)
            spark.strokeColor = .clear
            spark.position = center
            spark.zPosition = 10
            addChild(spark)
            spark.run(.sequence([
                .group([
                    .move(by: CGVector(dx: cos(angle) * distance, dy: sin(angle) * distance),
                          duration: 0.22),
                    .scale(to: 0.1, duration: 0.22),
                    .fadeOut(withDuration: 0.22)
                ]),
                .removeFromParent()
            ]))
        }
    }

    // MARK: - Удары о стенку

    func didBegin(_ contact: SKPhysicsContact) {
        let touchedWall = contact.bodyA.categoryBitMask & wallCategory != 0
            || contact.bodyB.categoryBitMask & wallCategory != 0
        guard touchedWall, contact.collisionImpulse >= wallHapticImpulse else { return }

        let now = CACurrentMediaTime()
        guard now - lastWallHaptic >= wallHapticInterval else { return }
        lastWallHaptic = now

        wallHaptics.impactOccurred(intensity: wallHapticIntensity)
        wallHaptics.prepare()
    }

    // MARK: - Жесты

    /// Попадание считаем по видимому лицу: центр и радиус круга.
    /// Из наложившихся берём верхний — он позже всех в списке детей.
    private func topmostClown(at point: CGPoint) -> SKSpriteNode? {
        clowns.last { node in
            let radius = max(node.size.width, node.size.height) / 2
            return hypot(point.x - node.position.x, point.y - node.position.y) <= radius
        }
    }

    private func addFinger(at point: CGPoint) {
        removeFinger()
        let node = SKNode()
        node.position = point
        let body = SKPhysicsBody(circleOfRadius: fingerRadius)
        body.isDynamic = false
        body.friction = 0.2
        body.restitution = 0
        // Своя категория, иначе палец сойдёт за стенку и даст ложный отклик.
        body.categoryBitMask = fingerCategory
        node.physicsBody = body
        addChild(node)
        fingerNode = node
    }

    private func removeFinger() {
        guard let node = fingerNode else { return }
        // Будим соседей, чтобы масса сомкнулась обратно.
        for clown in clowns where hypot(
            clown.position.x - node.position.x,
            clown.position.y - node.position.y
        ) < fingerRadius * 3 {
            clown.physicsBody?.isResting = false
        }
        node.removeFromParent()
        fingerNode = nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard trackedTouch == nil, let touch = touches.first else { return }
        trackedTouch = touch
        touchOrigin = touch.location(in: self)
        isDragging = false
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = trackedTouch, touches.contains(touch) else { return }
        let point = touch.location(in: self)
        if !isDragging,
           hypot(point.x - touchOrigin.x, point.y - touchOrigin.y) > dragThreshold {
            isDragging = true
            addFinger(at: touchOrigin)
        }
        if isDragging {
            fingerNode?.position = point
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = trackedTouch, touches.contains(touch) else { return }
        if isDragging {
            removeFinger()
        } else if let target = topmostClown(at: touch.location(in: self)) {
            pop(target)
        }
        trackedTouch = nil
        isDragging = false
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = trackedTouch, touches.contains(touch) else { return }
        removeFinger()
        trackedTouch = nil
        isDragging = false
    }

    // MARK: - Кадр

    override func update(_ currentTime: TimeInterval) {
        updateGravity()

        guard size.width > 0, size.height > 0 else { return }

        // Тех, кто всё же оказался за границами, вправляем обратно на месте.
        for node in clowns {
            let radius = max(node.size.width, node.size.height) / 2
            var position = node.position
            let minX = radius, maxX = size.width - radius
            let minY = radius, maxY = size.height - radius
            guard maxX > minX, maxY > minY else { continue }

            var corrected = false
            if position.x < minX { position.x = minX; corrected = true }
            if position.x > maxX { position.x = maxX; corrected = true }
            if position.y < minY { position.y = minY; corrected = true }
            if position.y > maxY { position.y = maxY; corrected = true }

            if corrected {
                node.position = position
                if let body = node.physicsBody {
                    body.velocity = CGVector(dx: body.velocity.dx * 0.2, dy: body.velocity.dy * 0.2)
                }
            }
        }
    }
}
