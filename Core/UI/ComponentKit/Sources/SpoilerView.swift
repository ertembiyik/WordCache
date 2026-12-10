public import SwiftUI

#if os(iOS)
import UIKit

final class SpoilerEmitterView: UIView {

    override class var layerClass: AnyClass {
        CAEmitterLayer.self
    }

    override var layer: CAEmitterLayer {
        // swiftlint:disable:next force_cast
        super.layer as! CAEmitterLayer
    }

    private let color: UIColor

    init(color: UIColor) {
        self.color = color

        super.init(frame: .zero)

        self.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (emitterView: SpoilerEmitterView, _) in
            emitterView.setUp()
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        self.layer.emitterPosition = CGPoint(x: self.bounds.midX, y: self.bounds.midY)
        self.layer.emitterSize = self.bounds.size
        self.layer.setValue(Self.birthRate(for: self.bounds.size), forKeyPath: "emitterCells.\(Self.cellName).birthRate")
    }

    private static let cellName = "speckle"

    /// Particles per square point per second; with a one-second lifetime that's the density on screen at any size.
    private static let density: CGFloat = 0.15

    private static func birthRate(for size: CGSize) -> Float {
        Float(min(max(size.width * size.height * Self.density, 0), 100_000))
    }

    /// A 2 pt dot; the emitter tints, scales and fades it.
    private static let speckle = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
        UIColor.white.setFill()
        context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 2, height: 2))
    }

    func setUp() {
        let emitterCell = CAEmitterCell()
        emitterCell.name = Self.cellName
        emitterCell.contents = Self.speckle.cgImage
        emitterCell.color = self.color.cgColor
        emitterCell.contentsScale = 1.2
        emitterCell.emissionRange = .pi * 2
        emitterCell.lifetime = 1
        emitterCell.scale = 0.5
        emitterCell.velocityRange = 20
        emitterCell.alphaRange = 1
        emitterCell.birthRate = Self.birthRate(for: self.bounds.size)

        self.layer.emitterShape = .rectangle
        self.layer.emitterCells = [emitterCell]
    }

}

struct SpoilerView: UIViewRepresentable {

    var isOn: Bool

    var color: UIColor

    func makeUIView(context _: Context) -> SpoilerEmitterView {
        let emitterView = SpoilerEmitterView(color: self.color)

        emitterView.setUp()

        return emitterView
    }

    func updateUIView(_ uiView: SpoilerEmitterView, context _: Context) {
        if self.isOn {
            uiView.layer.beginTime = CACurrentMediaTime()
        }

        uiView.layer.birthRate = self.isOn ? 1 : 0
    }

}
#else
import AppKit

final class SpoilerEmitterView: NSView {

    private let emitter = CAEmitterLayer()

    private let color: NSColor

    init(color: NSColor) {
        self.color = color

        super.init(frame: .zero)

        self.wantsLayer = true
        self.layer?.addSublayer(self.emitter)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool {
        true
    }

    override func layout() {
        super.layout()

        self.emitter.frame = self.bounds
        self.emitter.emitterPosition = CGPoint(x: self.bounds.midX, y: self.bounds.midY)
        self.emitter.emitterSize = self.bounds.size
        self.emitter.setValue(Self.birthRate(for: self.bounds.size), forKeyPath: "emitterCells.\(Self.cellName).birthRate")
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()

        self.setUp()
    }

    /// Clicks go to the row underneath.
    override func hitTest(_: NSPoint) -> NSView? {
        nil
    }

    private static let cellName = "speckle"

    /// Particles per square point per second; with a one-second lifetime that's the density on screen at any size.
    private static let density: CGFloat = 0.15

    private static func birthRate(for size: CGSize) -> Float {
        Float(min(max(size.width * size.height * Self.density, 0), 100_000))
    }

    /// A 2 pt dot; the emitter tints, scales and fades it.
    private static let speckle = NSImage(size: CGSize(width: 2, height: 2), flipped: false) { rect in
        NSColor.white.setFill()
        NSBezierPath(ovalIn: rect).fill()
        return true
    }.cgImage(forProposedRect: nil, context: nil, hints: nil)

    func setUp() {
        let emitterCell = CAEmitterCell()
        emitterCell.name = Self.cellName
        emitterCell.contents = Self.speckle
        // A dynamic colour resolves for the appearance that is current while it's read.
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            emitterCell.color = self.color.cgColor
        }
        emitterCell.contentsScale = 1.2
        emitterCell.emissionRange = .pi * 2
        emitterCell.lifetime = 1
        emitterCell.scale = 0.5
        emitterCell.velocityRange = 20
        emitterCell.alphaRange = 1
        emitterCell.birthRate = Self.birthRate(for: self.bounds.size)

        self.emitter.emitterShape = .rectangle
        self.emitter.emitterCells = [emitterCell]
    }

    func setEmitting(_ isOn: Bool) {
        if isOn {
            self.emitter.beginTime = CACurrentMediaTime()
        }

        self.emitter.birthRate = isOn ? 1 : 0
    }

}

struct SpoilerView: NSViewRepresentable {

    var isOn: Bool

    var color: NSColor

    func makeNSView(context _: Context) -> SpoilerEmitterView {
        let emitterView = SpoilerEmitterView(color: self.color)

        emitterView.setUp()

        return emitterView
    }

    func updateNSView(_ nsView: SpoilerEmitterView, context _: Context) {
        nsView.setEmitting(self.isOn)
    }

}
#endif

struct SpoilerModifier: ViewModifier {

    let isOn: Bool

    let color: PlatformColor

    init(isOn: Bool) {
        self.isOn = isOn
        #if os(iOS)
        self.color = .tertiaryLabel
        #else
        self.color = .tertiaryLabelColor
        #endif
    }

    func body(content: Content) -> some View {
        content.overlay {
            SpoilerView(isOn: self.isOn, color: self.color)
        }
    }
}

extension View {

    /// Hides text under moving speckles until `isOn` turns off.
    public func spoiler(isOn: Bool) -> some View {
        self
            .opacity(isOn ? 0 : 1)
            .modifier(SpoilerModifier(isOn: isOn))
            .animation(.default, value: isOn)
    }

}
