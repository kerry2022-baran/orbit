import UIKit

final class FocusViewController: SheetViewController {
    private let index: Int
    private var mission: Mission { return Mission.all[index] }
    private let time = UILabel()
    private let status = UILabel()
    private let progress = CAShapeLayer()
    private let button = PressControl(frame: .zero)
    private let buttonFill = GradientView(frame: .zero, colors: [])
    private let buttonText = UILabel()
    private var timer: Timer?
    private var end: Date?
    private var done = false
    private let stars = CAEmitterLayer()

    init(index: Int, origin: CGPoint) {
        self.index = index
        super.init(origin: origin)
    }
    required init?(coder: NSCoder) { fatalError("Not used") }

    override func build() {
        let w = view.bounds.width
        view.addSubview(makeLabel(mission.name, 28, .heavy, frame: CGRect(x: 24, y: 36, width: 240, height: 36)))

        let disc = GlassView(frame: CGRect(x: (w - 280) / 2, y: 130, width: 280, height: 280), live: false)
        view.addSubview(disc)
        let path = UIBezierPath(arcCenter: CGPoint(x: 140, y: 140), radius: 118,
                                startAngle: -.pi / 2, endAngle: .pi * 1.5, clockwise: true).cgPath
        progress.path = path
        progress.fillColor = nil
        progress.strokeColor = UIColor.black.cgColor
        progress.lineWidth = 16
        progress.lineCap = .round
        progress.strokeEnd = 0
        let ring = GradientView(frame: disc.bounds, colors: mission.colors)
        ring.layer.mask = progress
        disc.content.addSubview(ring)

        time.frame = CGRect(x: 0, y: 108, width: 280, height: 64)
        time.font = .monospacedDigitSystemFont(ofSize: 56, weight: .thin)
        time.textColor = .white
        time.textAlignment = .center
        time.text = format(mission.seconds)
        disc.content.addSubview(time)

        status.frame = CGRect(x: 30, y: 440, width: w - 60, height: 48)
        status.numberOfLines = 2
        status.textAlignment = .center
        status.textColor = UIColor(white: 1, alpha: 0.7)
        status.text = "Доведи сессию до конца, и появится планета."
        view.addSubview(status)

        button.frame = CGRect(x: 40, y: view.bounds.height - 110, width: w - 80, height: 60)
        buttonFill.gradient.colors = mission.colors.map { $0.cgColor }
        buttonFill.frame = button.bounds
        buttonFill.layer.cornerRadius = 30
        buttonText.frame = button.bounds
        buttonText.text = "Старт"
        buttonText.font = .systemFont(ofSize: 19, weight: .bold)
        buttonText.textColor = .black
        buttonText.textAlignment = .center
        button.embed(buttonFill)
        button.embed(buttonText)
        button.isAccessibilityElement = true
        button.accessibilityLabel = "Старт"
        button.action = { [weak self] in self?.buttonTapped() }
        view.addSubview(button)
        disc.enter(delay: 0.25)
        button.enter(delay: 0.4)
    }

    private func buttonTapped() {
        if done || end != nil {
            dismiss(animated: true)
            return
        }
        end = Date().addingTimeInterval(Double(mission.seconds))
        UIApplication.shared.isIdleTimerDisabled = true
        status.text = "В полёте. Свайп вниз, чтобы прервать."
        morph(title: "Прервать", width: 160)
        warp()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.update() }
    }

    private func morph(title: String, width: CGFloat) {
        button.accessibilityLabel = title
        buttonText.text = title
        UIView.animate(withDuration: 0.7, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.6,
                       options: .allowUserInteraction, animations: {
            self.button.bounds.size.width = width
            self.buttonFill.frame = self.button.bounds
            self.buttonText.frame = self.button.bounds
        })
    }

    private func warp() {
        let dot = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { ctx in
            UIColor.white.setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 4, height: 4))
        }
        let cell = CAEmitterCell()
        cell.contents = dot.cgImage
        cell.birthRate = 30
        cell.lifetime = 3
        cell.velocity = 60
        cell.yAcceleration = 0
        cell.emissionRange = .pi * 2
        cell.scale = 0.2
        cell.scaleSpeed = 0.5
        stars.emitterPosition = CGPoint(x: view.bounds.midX, y: 270)
        stars.emitterShape = .circle
        stars.emitterMode = .outline
        stars.emitterSize = CGSize(width: 290, height: 290)
        stars.emitterCells = [cell]
        stars.beginTime = CACurrentMediaTime()
        view.layer.insertSublayer(stars, at: 1)
    }

    private func update() {
        guard let end = end, !done else { return }
        let left = max(0, end.timeIntervalSinceNow)
        time.text = format(Int(ceil(left)))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        progress.strokeEnd = CGFloat(1 - left / Double(mission.seconds))
        CATransaction.commit()
        if left == 0 { complete() }
    }

    private func complete() {
        done = true
        timer?.invalidate()
        Store.shared.add(mission: index)
        status.text = "Открыта планета \(Store.shared.sessions.last?.name ?? "")"
        time.text = ""
        morph(title: "Смотреть орбиту", width: view.bounds.width - 80)

        let center = CGPoint(x: view.bounds.midX, y: 270)
        burst(at: center)
        stars.removeFromSuperlayer()
        let world = planet(150, seed: Store.shared.sessions.last?.seed ?? 0)
        world.center = center
        world.transform = CGAffineTransform(scaleX: 0.05, y: 0.05)
        view.addSubview(world)
        UIView.animate(withDuration: 1.2, delay: 0, usingSpringWithDamping: 0.4, initialSpringVelocity: 0.8,
                       options: [], animations: { world.transform = .identity })
    }

    private func burst(at point: CGPoint) {
        let dot = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { ctx in
            UIColor.white.setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        let emitter = CAEmitterLayer()
        emitter.emitterPosition = point
        emitter.emitterCells = mission.colors.map { color in
            let cell = CAEmitterCell()
            cell.contents = dot.cgImage
            cell.color = color.cgColor
            cell.birthRate = 140
            cell.lifetime = 1.4
            cell.velocity = 220
            cell.velocityRange = 90
            cell.emissionRange = .pi * 2
            cell.scaleRange = 0.5
            cell.alphaSpeed = -0.7
            return cell
        }
        emitter.beginTime = CACurrentMediaTime()
        view.layer.addSublayer(emitter)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { emitter.birthRate = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { emitter.removeFromSuperlayer() }
    }

    private func format(_ s: Int) -> String {
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    override func viewDidDisappear(_ animated: Bool) {
        timer?.invalidate()
        UIApplication.shared.isIdleTimerDisabled = false
        super.viewDidDisappear(animated)
    }
}
