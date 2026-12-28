import UIKit

final class HomeViewController: UIViewController {
    private var built = false
    private let system = UIView()
    private let counter = UILabel()
    private let info = UILabel()
    private var link: CADisplayLink?
    private var start: CFTimeInterval = 0
    private var shown = 0
    private var from = 0

    override var preferredStatusBarStyle: UIStatusBarStyle { return .lightContent }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard !built else { return }
        built = true
        let w = view.bounds.width
        view.addSubview(GradientView.aurora(view.bounds))

        let title = makeLabel("Твоя орбита", 17, .semibold, alpha: 0.7, frame: CGRect(x: 24, y: 34, width: 200, height: 22))
        counter.frame = CGRect(x: 24, y: 58, width: w - 48, height: 58)
        counter.font = .monospacedDigitSystemFont(ofSize: 48, weight: .heavy)
        counter.textColor = .white
        counter.adjustsFontSizeToFitWidth = true
        system.frame = CGRect(x: (w - 260) / 2, y: 134, width: 260, height: 236)
        view.addSubview(title)
        view.addSubview(counter)
        view.addSubview(system)
        info.frame = CGRect(x: 24, y: 114, width: w - 48, height: 18)
        info.font = .systemFont(ofSize: 13, weight: .medium)
        info.textColor = UIColor(white: 1, alpha: 0.55)
        view.addSubview(info)
        system.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapSystem(_:))))
        comet()
        addParallax(system, amount: 18)

        let log = PressControl(frame: CGRect(x: w - 100, y: 32, width: 80, height: 40))
        let pill = GlassView(frame: log.bounds, live: true)
        let text = makeLabel("Журнал", 15, .semibold, frame: log.bounds)
        text.textAlignment = .center
        pill.content.addSubview(text)
        log.embed(pill)
        log.isAccessibilityElement = true
        log.accessibilityLabel = "Открыть журнал"
        log.action = { [weak self, weak log] in
            guard let self = self, let log = log else { return }
            self.open(LogViewController(origin: log.center))
        }
        view.addSubview(log)

        for (i, mission) in Mission.all.enumerated() {
            let card = PressControl(frame: CGRect(x: 20, y: 372 + CGFloat(i) * 92, width: w - 40, height: 80))
            let glass = GlassView(frame: card.bounds, live: false)
            let orb = planet(40, seed: i)
            orb.center = CGPoint(x: 42, y: 40)
            glass.content.addSubview(orb)
            glass.content.addSubview(makeLabel(mission.name, 20, .bold, frame: CGRect(x: 80, y: 17, width: 220, height: 25)))
            glass.content.addSubview(makeLabel(mission.detail, 13, .medium, alpha: 0.65,
                                               frame: CGRect(x: 80, y: 44, width: 240, height: 18)))
            card.embed(glass)
            card.isAccessibilityElement = true
            card.accessibilityLabel = "Начать: \(mission.name), \(mission.detail)"
            card.action = { [weak self, weak card] in
                guard let self = self, let card = card else { return }
                self.open(FocusViewController(index: i, origin: card.center))
            }
            view.addSubview(card)
            card.enter(delay: 0.15 + Double(i) * 0.1)
        }
        reload()
    }

    private func open(_ sheet: SheetViewController) {
        guard presentedViewController == nil else { return }
        let before = Store.shared.sessions.count
        sheet.onClose = { [weak self] in
            if Store.shared.sessions.count != before { self?.reload() }
        }
        present(sheet, animated: true)
    }

    private func addParallax(_ target: UIView, amount: CGFloat) {
        let x = UIInterpolatingMotionEffect(keyPath: "center.x", type: .tiltAlongHorizontalAxis)
        let y = UIInterpolatingMotionEffect(keyPath: "center.y", type: .tiltAlongVerticalAxis)
        for effect in [x, y] {
            effect.minimumRelativeValue = -amount
            effect.maximumRelativeValue = amount
            target.addMotionEffect(effect)
        }
    }

    private func reload() {
        system.subviews.forEach { $0.removeFromSuperview() }
        system.layer.sublayers?.forEach { $0.removeFromSuperlayer() }
        let center = CGPoint(x: 130, y: 118)
        let sun = GradientView(frame: CGRect(x: 0, y: 0, width: 46, height: 46), colors: [.white, UIColor(white: 0.7, alpha: 1)])
        sun.layer.cornerRadius = 23
        sun.layer.shadowColor = UIColor.white.cgColor
        sun.layer.shadowOpacity = 1
        sun.layer.shadowRadius = 22
        sun.layer.shadowOffset = .zero
        sun.center = center
        system.addSubview(sun)

        let recent = Array(Store.shared.sessions.suffix(7))
        for (i, session) in recent.enumerated() {
            let radius = 40 + CGFloat(i) * 12
            let path = UIBezierPath(arcCenter: center, radius: radius, startAngle: CGFloat(i) * 2.3,
                                    endAngle: CGFloat(i) * 2.3 + .pi * 2, clockwise: true)
            let ring = CAShapeLayer()
            ring.path = path.cgPath
            ring.fillColor = nil
            ring.strokeColor = UIColor(white: 1, alpha: 0.1).cgColor
            system.layer.addSublayer(ring)

            let mission = Mission.all[session.mission]
            let body = planet(14 + CGFloat(mission.seconds) / 360, seed: session.seed)
            body.tag = Store.shared.sessions.count - recent.count + i + 1
            body.center = path.currentPoint
            system.addSubview(body)
            let orbit = CAKeyframeAnimation(keyPath: "position")
            orbit.path = path.cgPath
            orbit.calculationMode = .paced
            orbit.duration = 10 + Double(i) * 4
            orbit.repeatCount = .infinity
            orbit.isRemovedOnCompletion = false
            body.layer.add(orbit, forKey: "orbit")

            if i == recent.count - 1 {
                body.transform = CGAffineTransform(scaleX: 0.01, y: 0.01)
                UIView.animate(withDuration: 1, delay: 0.5, usingSpringWithDamping: 0.35, initialSpringVelocity: 1,
                               options: [], animations: { body.transform = .identity })
            }
        }
        let store = Store.shared
        info.text = store.sessions.isEmpty ? "Запусти первую миссию"
            : "\(store.rank). Дней подряд: \(store.streak). Нажми на планету"
        count(to: store.totalSeconds)
    }

    @objc private func tapSystem(_ tap: UITapGestureRecognizer) {
        let point = tap.location(in: system)
        var best: (index: Int, distance: CGFloat, position: CGPoint)?
        for body in system.subviews where body.tag > 0 {
            let position = body.layer.presentation()?.position ?? body.center
            let distance = hypot(position.x - point.x, position.y - point.y)
            if distance < best?.distance ?? 32 { best = (body.tag - 1, distance, position) }
        }
        guard let hit = best else { return }
        open(PlanetViewController(session: Store.shared.sessions[hit.index],
                                  origin: system.convert(hit.position, to: view)))
    }

    private func comet() {
        let tail = GradientView(frame: CGRect(x: -120, y: 0, width: 90, height: 2), colors: [.clear, .white])
        tail.gradient.startPoint = CGPoint(x: 0, y: 0.5)
        tail.gradient.endPoint = CGPoint(x: 1, y: 0.5)
        tail.transform = CGAffineTransform(rotationAngle: 0.45)
        view.addSubview(tail)
        let fly = CABasicAnimation(keyPath: "position")
        fly.fromValue = CGPoint(x: -60, y: 90)
        fly.toValue = CGPoint(x: view.bounds.width + 160, y: 310)
        fly.duration = 1.1
        let group = CAAnimationGroup()
        group.animations = [fly]
        group.duration = 7
        group.repeatCount = .infinity
        group.isRemovedOnCompletion = false
        tail.layer.add(group, forKey: "comet")
    }

    private func count(to target: Int) {
        link?.invalidate()
        from = shown
        shown = target
        start = CACurrentMediaTime()
        link = CADisplayLink(target: self, selector: #selector(tick))
        link?.add(to: .main, forMode: .common)
    }

    @objc private func tick() {
        let t = min(1, (CACurrentMediaTime() - start) / 1.2)
        let eased = 1 - pow(1 - t, 3)
        counter.text = durationText(from + Int(Double(shown - from) * eased))
        if t >= 1 {
            link?.invalidate()
            link = nil
        }
    }
}
