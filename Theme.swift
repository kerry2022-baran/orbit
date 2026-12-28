import UIKit

extension UIColor {
    convenience init(hex: Int) {
        self.init(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                  blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
}

func makeLabel(_ text: String, _ size: CGFloat, _ weight: UIFont.Weight,
               alpha: CGFloat = 1, frame: CGRect) -> UILabel {
    let label = UILabel(frame: frame)
    label.text = text
    label.font = .systemFont(ofSize: size, weight: weight)
    label.textColor = UIColor(white: 1, alpha: alpha)
    return label
}

final class GradientView: UIView {
    override class var layerClass: AnyClass { return CAGradientLayer.self }
    var gradient: CAGradientLayer { return layer as! CAGradientLayer }

    init(frame: CGRect, colors: [UIColor]) {
        super.init(frame: frame)
        gradient.colors = colors.map { $0.cgColor }
        gradient.startPoint = .zero
        gradient.endPoint = CGPoint(x: 1, y: 1)
        isUserInteractionEnabled = false
    }
    required init?(coder: NSCoder) { fatalError("Not used") }

    func drift(to colors: [UIColor]) {
        let anim = CABasicAnimation(keyPath: "colors")
        anim.toValue = colors.map { $0.cgColor }
        anim.duration = 6
        anim.autoreverses = true
        anim.repeatCount = .infinity
        anim.isRemovedOnCompletion = false
        gradient.add(anim, forKey: "drift")
    }

    static func aurora(_ frame: CGRect) -> GradientView {
        let view = GradientView(frame: frame, colors: [UIColor(hex: 0x262626), UIColor(hex: 0x000000), UIColor(hex: 0x141414)])
        view.drift(to: [UIColor(hex: 0x000000), UIColor(hex: 0x1C1C1C), UIColor(hex: 0x000000)])
        for i in 0..<70 {
            let star = CALayer()
            let size = CGFloat(i % 3 + 1)
            star.frame = CGRect(x: .random(in: 0...frame.width), y: .random(in: 0...frame.height), width: size, height: size)
            star.cornerRadius = size / 2
            star.backgroundColor = UIColor.white.cgColor
            let twinkle = CABasicAnimation(keyPath: "opacity")
            twinkle.fromValue = 0.1
            twinkle.toValue = 0.8
            twinkle.duration = .random(in: 0.8...2.5)
            twinkle.autoreverses = true
            twinkle.repeatCount = .infinity
            twinkle.isRemovedOnCompletion = false
            star.add(twinkle, forKey: "twinkle")
            view.layer.addSublayer(star)
        }
        return view
    }
}

/// Frosted card. Use live blur sparingly; `live: false` is a cheap translucent imitation.
final class GlassView: UIView {
    let content: UIView

    init(frame: CGRect, live: Bool) {
        let surface: UIView
        if live {
            let blur = UIVisualEffectView(effect: UIBlurEffect(style: .dark))
            surface = blur
            content = blur.contentView
        } else {
            surface = UIView()
            surface.backgroundColor = UIColor(white: 1, alpha: 0.09)
            content = surface
        }
        super.init(frame: frame)
        surface.frame = bounds
        surface.layer.cornerRadius = 24
        surface.layer.borderWidth = 0.5
        surface.layer.borderColor = UIColor(white: 1, alpha: 0.25).cgColor
        surface.clipsToBounds = true
        addSubview(surface)
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 18
        layer.shadowOffset = CGSize(width: 0, height: 10)
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 24).cgPath
    }
    required init?(coder: NSCoder) { fatalError("Not used") }
}

/// Springy control: stands in for haptics, which iPhone 6 cannot play.
final class PressControl: UIControl {
    var action: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError("Not used") }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0.8,
                           options: [.allowUserInteraction, .beginFromCurrentState], animations: {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.94, y: 0.94) : .identity
                self.alpha = self.isHighlighted ? 0.8 : 1
            })
        }
    }
    @objc private func tapped() { action?() }

    func embed(_ view: UIView) {
        view.isUserInteractionEnabled = false
        addSubview(view)
    }
}

extension UIView {
    func enter(delay: Double) {
        alpha = 0
        transform = CGAffineTransform(translationX: 0, y: 40).scaledBy(x: 0.92, y: 0.92)
        UIView.animate(withDuration: 0.8, delay: delay, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.4,
                       options: .allowUserInteraction, animations: {
            self.alpha = 1
            self.transform = .identity
        })
    }
}

private func surface(_ seed: Int, _ d: CGFloat) -> UIImage {
    var state = UInt64(seed + 11)
    func rnd() -> CGFloat {
        state = (state &* 1103515245 &+ 12345) % 2147483648
        return CGFloat(state >> 8) / CGFloat(1 << 23)
    }
    let w = d * 2
    return UIGraphicsImageRenderer(size: CGSize(width: w, height: d)).image { ctx in
        UIColor(white: 0.62, alpha: 1).setFill()
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: d))
        if seed % 3 == 1 {
            var y: CGFloat = 0
            while y < d {
                let h = d * (0.03 + 0.1 * rnd())
                UIColor(white: 0.3 + 0.65 * rnd(), alpha: 1).setFill()
                ctx.fill(CGRect(x: 0, y: y, width: w, height: h))
                y += h
            }
        }
        for _ in 0..<45 {
            let r = d * (0.015 + 0.09 * rnd() * rnd())
            let x = rnd() * w
            let y = rnd() * d
            let tone = 0.2 + 0.7 * rnd()
            for shift in [-w, 0, w] {
                UIColor(white: tone, alpha: 0.6).setFill()
                ctx.cgContext.fillEllipse(in: CGRect(x: x + shift - r, y: y - r, width: r * 2, height: r * 1.7))
            }
        }
    }
}

private func shade(_ d: CGFloat) -> UIImage {
    return UIGraphicsImageRenderer(size: CGSize(width: d, height: d)).image { ctx in
        let colors = [UIColor(white: 1, alpha: 0.25).cgColor, UIColor(white: 0, alpha: 0.1).cgColor,
                      UIColor(white: 0, alpha: 0.95).cgColor] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors,
                                        locations: [0, 0.45, 1]) else { return }
        let light = CGPoint(x: d * 0.3, y: d * 0.28)
        ctx.cgContext.drawRadialGradient(gradient, startCenter: light, startRadius: 0, endCenter: light,
                                         endRadius: d * 0.85, options: .drawsAfterEndLocation)
    }
}

/// A spinning procedural planet. The seed decides its surface and rings.
func planet(_ d: CGFloat, seed: Int) -> UIView {
    let view = UIView(frame: CGRect(x: 0, y: 0, width: d, height: d))
    view.isUserInteractionEnabled = false
    view.layer.shadowColor = UIColor.white.cgColor
    view.layer.shadowOpacity = 0.35
    view.layer.shadowRadius = d / 7
    view.layer.shadowOffset = .zero
    view.layer.shadowPath = UIBezierPath(ovalIn: view.bounds).cgPath

    let globe = UIView(frame: view.bounds)
    globe.layer.cornerRadius = d / 2
    globe.clipsToBounds = true
    let strip = UIView(frame: CGRect(x: 0, y: 0, width: d * 4, height: d))
    let texture = surface(seed, d)
    for i in 0..<2 {
        let image = UIImageView(image: texture)
        image.frame.origin.x = CGFloat(i) * d * 2
        strip.addSubview(image)
    }
    let spin = CABasicAnimation(keyPath: "transform.translation.x")
    spin.toValue = -d * 2
    spin.duration = 24
    spin.repeatCount = .infinity
    spin.isRemovedOnCompletion = false
    strip.layer.add(spin, forKey: "spin")
    globe.addSubview(strip)
    globe.addSubview(UIImageView(image: shade(d)))
    view.addSubview(globe)

    if seed % 3 == 2 {
        for front in [false, true] {
            let arc = UIBezierPath(arcCenter: .zero, radius: d * 0.82, startAngle: front ? 0 : .pi,
                                   endAngle: front ? .pi : .pi * 2, clockwise: true)
            arc.apply(CGAffineTransform(scaleX: 1, y: 0.28))
            arc.apply(CGAffineTransform(rotationAngle: -0.3))
            arc.apply(CGAffineTransform(translationX: d / 2, y: d / 2))
            let ring = CAShapeLayer()
            ring.path = arc.cgPath
            ring.fillColor = nil
            ring.strokeColor = UIColor(white: 0.85, alpha: 0.8).cgColor
            ring.lineWidth = max(1, d * 0.05)
            view.layer.insertSublayer(ring, at: front ? UInt32(view.layer.sublayers?.count ?? 0) : 0)
        }
    }
    return view
}
