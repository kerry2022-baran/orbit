import UIKit

/// Fly-up to a single planet: zoom from its orbit, a moon, and pinch to get closer.
final class PlanetViewController: SheetViewController {
    private let session: Session
    private let start: CGPoint
    private let globe = UIView(frame: CGRect(x: 0, y: 0, width: 210, height: 210))

    init(session: Session, origin: CGPoint) {
        self.session = session
        self.start = origin
        super.init(origin: origin)
    }
    required init?(coder: NSCoder) { fatalError("Not used") }

    override func build() {
        let w = view.bounds.width
        view.addSubview(makeLabel(session.name, 34, .heavy, frame: CGRect(x: 24, y: 34, width: w - 100, height: 42)))
        view.addSubview(makeLabel(session.kind, 15, .medium, alpha: 0.6, frame: CGRect(x: 24, y: 78, width: w - 48, height: 20)))

        let target = CGPoint(x: w / 2, y: 290)
        globe.center = target
        let world = planet(210, seed: session.seed)
        globe.addSubview(world)
        view.addSubview(globe)

        let moon = planet(30, seed: session.seed / 3 * 3)
        globe.addSubview(moon)
        let path = UIBezierPath(ovalIn: CGRect(x: -45, y: 70, width: 300, height: 90))
        let orbit = CAKeyframeAnimation(keyPath: "position")
        orbit.path = path.cgPath
        orbit.calculationMode = .paced
        let depth = CAKeyframeAnimation(keyPath: "zPosition")
        depth.values = [10, -10]
        depth.keyTimes = [0, 0.5, 1]
        depth.calculationMode = .discrete
        let group = CAAnimationGroup()
        group.animations = [orbit, depth]
        group.duration = 8
        group.repeatCount = .infinity
        group.isRemovedOnCompletion = false
        moon.layer.add(group, forKey: "moon")

        globe.center = start
        globe.transform = CGAffineTransform(scaleX: 0.08, y: 0.08).rotated(by: -1.2)
        UIView.animate(withDuration: 1.5, delay: 0.1, usingSpringWithDamping: 0.72, initialSpringVelocity: 0.2,
                       options: .allowUserInteraction, animations: {
            self.globe.center = target
            self.globe.transform = .identity
        })

        for i in 0..<3 {
            let wave = CAShapeLayer()
            wave.frame = CGRect(x: target.x - 115, y: target.y - 115, width: 230, height: 230)
            wave.path = UIBezierPath(ovalIn: wave.bounds).cgPath
            wave.fillColor = nil
            wave.strokeColor = UIColor.white.cgColor
            wave.opacity = 0
            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = 0.4
            grow.toValue = 2
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0.6
            fade.toValue = 0
            let pulse = CAAnimationGroup()
            pulse.animations = [grow, fade]
            pulse.duration = 1.4
            pulse.beginTime = CACurrentMediaTime() + 0.6 + Double(i) * 0.25
            wave.add(pulse, forKey: "wave")
            view.layer.insertSublayer(wave, at: 1)
        }

        let card = GlassView(frame: CGRect(x: 20, y: view.bounds.height - 150, width: w - 40, height: 116), live: true)
        let format = DateFormatter()
        format.locale = Locale(identifier: "ru_RU")
        format.dateStyle = .long
        format.timeStyle = .short
        let mission = Mission.all[session.mission]
        let lines = ["Миссия: \(mission.name), \(durationText(mission.seconds))", "Открыта: \(format.string(from: session.date))",
                     "Сведи или разведи пальцы, чтобы приблизить"]
        for (i, line) in lines.enumerated() {
            card.content.addSubview(makeLabel(line, i == 2 ? 12 : 15, .semibold, alpha: i == 2 ? 0.5 : 1,
                                              frame: CGRect(x: 18, y: 18 + CGFloat(i) * 29, width: w - 70, height: 22)))
        }
        view.addSubview(card)
        card.enter(delay: 0.7)
        view.addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinch(_:))))
    }

    @objc private func pinch(_ gesture: UIPinchGestureRecognizer) {
        if gesture.state == .changed {
            let scale = max(0.6, min(2.4, gesture.scale))
            globe.transform = CGAffineTransform(scaleX: scale, y: scale)
        } else if gesture.state == .ended || gesture.state == .cancelled {
            UIView.animate(withDuration: 0.8, delay: 0, usingSpringWithDamping: 0.55, initialSpringVelocity: 0.5,
                           options: .allowUserInteraction, animations: { self.globe.transform = .identity })
        }
    }
}
