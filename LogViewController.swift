import UIKit

final class LogViewController: SheetViewController {
    override func build() {
        let w = view.bounds.width
        view.addSubview(makeLabel("Flight log", 28, .heavy, frame: CGRect(x: 24, y: 36, width: 240, height: 36)))

        var skeletons: [UIView] = []
        for frame in [CGRect(x: 20, y: 96, width: w - 40, height: 220),
                      CGRect(x: 20, y: 340, width: w - 40, height: 120),
                      CGRect(x: 20, y: 476, width: w - 40, height: 120)] {
            let block = GlassView(frame: frame, live: false)
            let shine = GradientView(frame: block.bounds, colors: [.clear, UIColor(white: 1, alpha: 0.18), .clear])
            shine.gradient.startPoint = CGPoint(x: 0, y: 0.5)
            shine.gradient.endPoint = CGPoint(x: 1, y: 0.5)
            shine.gradient.locations = [-1, -0.5, 0]
            let sweep = CABasicAnimation(keyPath: "locations")
            sweep.toValue = [1, 1.5, 2]
            sweep.duration = 0.8
            sweep.repeatCount = .infinity
            shine.gradient.add(sweep, forKey: "shimmer")
            block.content.addSubview(shine)
            view.addSubview(block)
            skeletons.append(block)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            UIView.animate(withDuration: 0.25, animations: { skeletons.forEach { $0.alpha = 0 } },
                           completion: { _ in
                skeletons.forEach { $0.removeFromSuperview() }
                self?.showContent()
            })
        }
    }

    private func showContent() {
        let w = view.bounds.width
        let chart = GlassView(frame: CGRect(x: 20, y: 96, width: w - 40, height: 220), live: true)
        view.addSubview(chart)
        chart.enter(delay: 0)

        let week = Store.shared.week
        let top = CGFloat(max(1, week.map { $0.minutes }.max() ?? 1))
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEEE"
        let step = (w - 72) / 7
        for (i, item) in week.enumerated() {
            let x = 16 + CGFloat(i) * step + (step - 22) / 2
            let height = max(8, 140 * CGFloat(item.minutes) / top)
            let bar = GradientView(frame: CGRect(x: x, y: 180 - height, width: 22, height: height),
                                   colors: Mission.all[1].colors)
            bar.layer.cornerRadius = min(11, height / 2)
            chart.content.addSubview(bar)
            let day = makeLabel(formatter.string(from: item.day), 12, .semibold, alpha: 0.6,
                                frame: CGRect(x: x, y: 188, width: 22, height: 16))
            day.textAlignment = .center
            chart.content.addSubview(day)
            let value = makeLabel("\(item.minutes)", 11, .medium, alpha: 0.8,
                                  frame: CGRect(x: x - 6, y: 160 - height, width: 34, height: 14))
            value.textAlignment = .center
            chart.content.addSubview(value)

            bar.layer.anchorPoint = CGPoint(x: 0.5, y: 1)
            bar.layer.position.y = 180
            bar.transform = CGAffineTransform(scaleX: 1, y: 0.01)
            UIView.animate(withDuration: 0.9, delay: 0.15 + Double(i) * 0.06, usingSpringWithDamping: 0.6,
                           initialSpringVelocity: 0.5, options: [], animations: { bar.transform = .identity })
        }

        let time = DateFormatter()
        time.dateStyle = .medium
        for (i, session) in Store.shared.sessions.suffix(4).reversed().enumerated() {
            let mission = Mission.all[session.mission]
            let row = GlassView(frame: CGRect(x: 20, y: 336 + CGFloat(i) * 74, width: w - 40, height: 62), live: false)
            let orb = planet(26, mission.colors)
            orb.center = CGPoint(x: 34, y: 31)
            row.content.addSubview(orb)
            row.content.addSubview(makeLabel(mission.name, 17, .bold, frame: CGRect(x: 62, y: 10, width: 180, height: 22)))
            row.content.addSubview(makeLabel(time.string(from: session.date), 12, .medium, alpha: 0.6,
                                             frame: CGRect(x: 62, y: 34, width: 180, height: 16)))
            let minutes = makeLabel("\(mission.minutes) min", 15, .semibold,
                                    frame: CGRect(x: w - 136, y: 20, width: 80, height: 22))
            minutes.textAlignment = .right
            row.content.addSubview(minutes)
            view.addSubview(row)
            row.enter(delay: 0.2 + Double(i) * 0.08)
        }
        // Keep the close button above the new content.
        if let close = view.subviews.first(where: { $0.accessibilityLabel == "Close" }) {
            view.bringSubviewToFront(close)
        }
    }
}
