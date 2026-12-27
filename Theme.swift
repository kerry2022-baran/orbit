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
        let view = GradientView(frame: frame, colors: [UIColor(hex: 0x1B1464), UIColor(hex: 0x070B24), UIColor(hex: 0x3B0F52)])
        view.drift(to: [UIColor(hex: 0x063B5C), UIColor(hex: 0x120A38), UIColor(hex: 0x14105A)])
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

func planet(_ size: CGFloat, _ colors: [UIColor]) -> GradientView {
    let view = GradientView(frame: CGRect(x: 0, y: 0, width: size, height: size), colors: colors)
    view.layer.cornerRadius = size / 2
    view.layer.shadowColor = colors[0].cgColor
    view.layer.shadowOpacity = 0.9
    view.layer.shadowRadius = size / 3
    view.layer.shadowOffset = .zero
    view.layer.shadowPath = UIBezierPath(ovalIn: view.bounds).cgPath
    return view
}
