import UIKit

/// Circular reveal on present, draggable sink-away on dismiss.
final class RevealTransition: NSObject, UIViewControllerAnimatedTransitioning {
    private let presenting: Bool
    private let origin: CGPoint
    private let interactive: Bool

    init(presenting: Bool, origin: CGPoint, interactive: Bool = false) {
        self.presenting = presenting
        self.origin = origin
        self.interactive = interactive
    }

    func transitionDuration(using ctx: UIViewControllerContextTransitioning?) -> TimeInterval {
        return presenting ? 0.6 : 0.4
    }

    func animateTransition(using ctx: UIViewControllerContextTransitioning) {
        let duration = transitionDuration(using: ctx)
        if presenting {
            guard let view = ctx.view(forKey: .to), let vc = ctx.viewController(forKey: .to) else {
                ctx.completeTransition(false)
                return
            }
            view.frame = ctx.finalFrame(for: vc)
            ctx.containerView.addSubview(view)
            view.layoutIfNeeded()

            func circle(_ r: CGFloat) -> CGPath {
                return UIBezierPath(ovalIn: CGRect(x: origin.x - r, y: origin.y - r, width: r * 2, height: r * 2)).cgPath
            }
            let radius = hypot(view.bounds.width, view.bounds.height)
            let mask = CAShapeLayer()
            mask.path = circle(radius)
            view.layer.mask = mask

            CATransaction.begin()
            CATransaction.setCompletionBlock {
                view.layer.mask = nil
                ctx.completeTransition(!ctx.transitionWasCancelled)
            }
            let anim = CABasicAnimation(keyPath: "path")
            anim.fromValue = circle(10)
            anim.toValue = circle(radius)
            anim.duration = duration
            anim.timingFunction = CAMediaTimingFunction(controlPoints: 0.7, 0, 0.2, 1)
            mask.add(anim, forKey: "reveal")
            CATransaction.commit()
        } else {
            guard let view = ctx.view(forKey: .from) else {
                ctx.completeTransition(false)
                return
            }
            view.clipsToBounds = true
            UIView.animate(withDuration: duration, delay: 0,
                           options: interactive ? .curveLinear : .curveEaseIn, animations: {
                view.transform = CGAffineTransform(translationX: 0, y: view.bounds.height).scaledBy(x: 0.8, y: 0.8)
                view.layer.cornerRadius = 40
            }, completion: { _ in
                if ctx.transitionWasCancelled {
                    view.transform = .identity
                    view.layer.cornerRadius = 0
                }
                ctx.completeTransition(!ctx.transitionWasCancelled)
            })
        }
    }
}

/// Base class for screens that open from a point and close with a downward drag.
class SheetViewController: UIViewController, UIViewControllerTransitioningDelegate {
    var onClose: (() -> Void)?
    private let origin: CGPoint
    private var interactor: UIPercentDrivenInteractiveTransition?
    private var built = false

    init(origin: CGPoint) {
        self.origin = origin
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .custom
        modalPresentationCapturesStatusBarAppearance = true
        transitioningDelegate = self
    }
    required init?(coder: NSCoder) { fatalError("Not used") }

    override var preferredStatusBarStyle: UIStatusBarStyle { return .lightContent }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard !built else { return }
        built = true
        view.addSubview(GradientView.aurora(view.bounds))
        view.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(pan(_:))))
        build()

        let close = PressControl(frame: CGRect(x: view.bounds.width - 64, y: 32, width: 44, height: 44))
        close.embed(makeLabel("✕", 20, .semibold, frame: close.bounds))
        (close.subviews.first as? UILabel)?.textAlignment = .center
        close.accessibilityLabel = "Закрыть"
        close.isAccessibilityElement = true
        close.action = { [weak self] in self?.dismiss(animated: true) }
        view.addSubview(close)
    }

    func build() {}

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        onClose?()
    }

    @objc private func pan(_ gesture: UIPanGestureRecognizer) {
        let progress = max(0, min(1, gesture.translation(in: view.window).y / view.bounds.height))
        switch gesture.state {
        case .began:
            guard gesture.velocity(in: view.window).y > 0 else { return }
            interactor = UIPercentDrivenInteractiveTransition()
            dismiss(animated: true)
        case .changed:
            interactor?.update(progress)
        case .ended, .cancelled:
            let flick = gesture.velocity(in: view.window).y > 900
            if gesture.state == .ended && (progress > 0.3 || flick) {
                interactor?.finish()
            } else {
                interactor?.cancel()
            }
            interactor = nil
        default:
            break
        }
    }

    func animationController(forPresented presented: UIViewController, presenting: UIViewController,
                             source: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        return RevealTransition(presenting: true, origin: origin)
    }
    func animationController(forDismissed dismissed: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        return RevealTransition(presenting: false, origin: origin, interactive: interactor != nil)
    }
    func interactionControllerForDismissal(using animator: UIViewControllerAnimatedTransitioning) -> UIViewControllerInteractiveTransitioning? {
        return interactor
    }
}
