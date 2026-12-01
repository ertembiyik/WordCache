public import SwiftUI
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
    }

    /// A 2 pt dot; the emitter tints, scales and fades it.
    private static let speckle = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
        UIColor.white.setFill()
        context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 2, height: 2))
    }

    func setUp() {
        let emitterCell = CAEmitterCell()
        emitterCell.contents = Self.speckle.cgImage
        emitterCell.color = self.color.cgColor
        emitterCell.contentsScale = 1.2
        emitterCell.emissionRange = .pi * 2
        emitterCell.lifetime = 1
        emitterCell.scale = 0.5
        emitterCell.velocityRange = 20
        emitterCell.alphaRange = 1
        emitterCell.birthRate = 500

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

struct SpoilerModifier: ViewModifier {

    let isOn: Bool

    let color: UIColor

    init(isOn: Bool, color: UIColor = .tertiaryLabel) {
        self.isOn = isOn
        self.color = color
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
