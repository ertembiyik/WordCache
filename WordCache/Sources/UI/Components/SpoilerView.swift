import SwiftUI

final class EmitterView: UIView {

    override class var layerClass: AnyClass {
        CAEmitterLayer.self
    }

    override var layer: CAEmitterLayer {
        super.layer as! CAEmitterLayer
    }

    private let color: UIColor

    init(color: UIColor) {
        self.color = color

        super.init(frame: .zero)

        self.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (emitterView: EmitterView, _) in
            emitterView.setUp()
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()

        self.layer.emitterPosition = .init(x: bounds.size.width / 2,
                                      y: bounds.size.height / 2)
        self.layer.emitterSize = bounds.size
    }

    func setUp() {
        let emitterCell = CAEmitterCell()
        emitterCell.contents = WordCacheAsset.Assets.textSpeckleNormal.image.cgImage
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

    func makeUIView(context: Context) -> EmitterView {
        let emitterView = EmitterView(color: self.color)

        emitterView.setUp()

        return emitterView
    }

    func updateUIView(_ uiView: EmitterView, context: Context) {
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

    func spoiler(isOn: Bool) -> some View {
        self
            .opacity(isOn ? 0 : 1)
            .modifier(SpoilerModifier(isOn: isOn))
            .animation(.default, value: isOn)
    }

}
