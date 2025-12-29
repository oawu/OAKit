//
//  File.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/24.
//

import UIKit

@MainActor
public extension OA.HUD {
    public static var scene: UIWindowScene? = nil
    public static var mainWindow: UIWindow? = nil

    private static var _window: _Window? = nil
    private static var _vc: _VC? = nil

    public static var progress: Float? {
        get { self._vc?.progress }
        set { self._vc?.progress = newValue }
    }

    typealias CompletionClosure = () -> ()

    @discardableResult public static func show(icon: Icon = .loading, title: String? = nil, description: String? = nil, animated: Bool = true, completion: CompletionClosure? = nil) -> OA.HUD.Type {
        if Self.scene == nil {
            Self.scene = UIApplication.shared.connectedScenes.filter ({ $0.activationState == .foregroundActive }).first as? UIWindowScene
        }

        guard let scene = Self.scene else {
            return OA.HUD.self
        }

        if let vc = self._vc {
            vc.show(icon: icon, title: title ?? "", description: description ?? "", animated: animated, popup: false, completion: completion)
            return OA.HUD.self
        }

        self._vc = _VC()
        self._window = .init(scene: scene)
        self._window?.frame = .init(x: 0, y: 0, width: UIScreen.main.bounds.size.width, height: UIScreen.main.bounds.size.height)
        self._window?.windowLevel = UIWindow.Level.alert - 1
        self._window?.rootViewController = self._vc
        self._window?.isHidden = false
        self._window?.makeKeyAndVisible()

        self._vc?.show(icon: icon, title: title ?? "", description: description ?? "", animated: animated, popup: true, completion: completion)
        return OA.HUD.self
    }

    static public func hide(delay: TimeInterval? = nil, animated: Bool = true, completion: (() -> ())? = nil) {
        OA.Timer.delay(key: "__OA.HUD.hide__", second: delay ?? 0) {
            let viewController: _VC? = self._window?.rootViewController as? _VC
            viewController?.hide(animated: animated) {
                self._window?.rootViewController = nil
                self._window?.resignKey()
                self._window?.removeFromSuperview()
                self._window?.isHidden = true
                self._window = nil

                self._vc = nil

                completion?()
            }
        }
    }
}

public extension OA.HUD {
    enum Icon {
        case loading, done, fail, progress
    }
}

private extension OA.HUD {
    fileprivate class _Window: UIWindow {
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
        init(scene: UIWindowScene) {
            super.init(windowScene: scene)
            print("🟢 OA.HUD._Window \(OA.Helper.id(obj: self))")
        }
        deinit {
            print("🔴 OA.HUD._Window \(OA.Helper.id(obj: self))")
        }
    }
    fileprivate struct _Weak {
        weak var layer: CAShapeLayer?
    }
    fileprivate class _VC: UIViewController {
        private let _boxSize: CGFloat = 200
        private let _boxPadding: UIEdgeInsets = .init(top: 20, left: 16, bottom: 20, right: 16)
        private let _cornerRadius: CGFloat = 20

        private lazy var _cover: UIView = .init()
        private lazy var _box: UIView = .init()

        private lazy var _container: UIView = .init()
        private lazy var _anis: [UIViewPropertyAnimator] = []
        private weak var _progressView: OA.View.CircularProgress?

        public var progress: Float? {
            get {
                guard let progressView = self._progressView else { return nil }
                return .init(progressView.progress)
            }
            set {
                guard let newValue else { return }
                let val: CGFloat = .init(newValue)
                self._progressView?.progress = val <= 0 ? 0 : (val >= 1 ? 1 : val)
            }
        }
        
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
        init() {
            super.init(nibName: nil, bundle: nil)
            print("🔴 OA.HUD._VC \(OA.Helper.id(obj: self))")
        }
        deinit {
            print("🟢 OA.HUD._VC \(OA.Helper.id(obj: self))")
        }
        
        private var _lay: OA.Layout.Constraint?

        public override func viewDidLoad() {
            super.viewDidLoad()

            self._cover.alpha = 0
            self._cover.backgroundColor = .init(white: 0.0, alpha: 0.2)
            self._cover.add(to: self.view) { $0.fit() }

            self._box.alpha = 0
            self._box.layer.cornerRadius = self._cornerRadius
            self._box.blur(style: .systemMaterial)
            self._box.shadow(x: 0, y: 1, radius: 40, color: UIColor.black, opacity: 0.1)

            self._lay = self._box.add(to: self.view).height(self._boxSize).lessThanOrEqual().enable

            self._box.add(to: self.view) {
                $0.width(self._boxSize)
                $0.height(0).greaterThanOrEqual()
                $0.center()
            }

            self._container.add(to: self._box) {
                $0.fit(margin: self._boxPadding)
            }
        }

        @discardableResult fileprivate func show(icon: Icon, title: String, description: String, animated: Bool, popup: Bool, completion: CompletionClosure? = nil) -> Self {
            self._container.removeSubviews()

            if let lay = self._lay {
                NSLayoutConstraint.deactivate([lay])
                NSLayoutConstraint.activate([lay])
            }

            let layers: [_Weak]
            switch icon {
            case .progress: layers = self._progress(title: title, description: description).map { .init(layer: $0) }
            case .loading: layers = self._loading(title: title, description: description).map { .init(layer: $0) }
            case .done: layers = self._done(title: title, description: description).map { .init(layer: $0) }
            case .fail: layers = self._fail(title: title, description: description).map { .init(layer: $0) }
            }

            OA.Timer.clean(key: "__OA.HUD.hide__icon.animation__")

            for ani in self._anis { ani.stopAnimation(true) }

            guard animated else {
                for layer in layers { layer.layer?.strokeEnd = 1 }

                self._cover.alpha = 1
                self._box.alpha = 1
                self._box.transform = .init(scaleX: 1, y: 1)
                completion?()
                return self
            }

            OA.Timer.delay(key: "__OA.HUD.hide__icon.animation__", second: 0.25, closure: {
                let animation: CABasicAnimation = .init(keyPath: "strokeEnd")
                animation.fromValue = 0
                animation.toValue = 1
                animation.duration = 0.25
                animation.timingFunction = CAMediaTimingFunction(name: .easeOut)
                for layer in layers {
                    layer.layer?.strokeEnd = 1
                    layer.layer?.add(animation, forKey: "checkmarkStrokeAnim")
                }
            })

            guard popup else {
                self._cover.alpha = 1
                self._box.alpha = 1
                self._box.transform = .init(scaleX: 1, y: 1)
                completion?()
                return self
            }
            self._anis.append(UIViewPropertyAnimator.runningPropertyAnimator(withDuration: 0.2, delay: 0, options: [.curveEaseOut, .transitionCrossDissolve, .allowUserInteraction], animations: { [weak self] in self?._cover.alpha = 1 }, completion: nil))
            self._anis.append(UIViewPropertyAnimator.runningPropertyAnimator(withDuration: 0.3, delay: 0.1, options: [.curveEaseIn, .transitionCrossDissolve, .allowUserInteraction], animations: { [weak self] in self?._box.alpha = 1 }, completion: nil))

            self._box.transform = .init(scaleX: 0.65, y: 0.65)
            let ani: UIViewPropertyAnimator = .init(duration: 0.45, dampingRatio: 0.44, animations: { [weak self] in self?._box.transform = .init(scaleX: 1, y: 1) })
            ani.addCompletion { _ in completion?() }
            ani.startAnimation(afterDelay: 0.2)
            self._anis.append(ani)
            return self
        }

        public func hide(animated: Bool = true, completion: (() -> ())? = nil) {
            self._anis.forEach { $0.stopAnimation(true) }

            guard animated else {
                self._box.alpha = 0
                self._cover.alpha = 0
                self._box.transform = .init(scaleX: 0.85, y: 0.85)
                return completion?() ?? ()
            }

            UIViewPropertyAnimator.runningPropertyAnimator(withDuration: 0.3, delay: 0, options: [.curveEaseOut, .transitionCrossDissolve, .allowUserInteraction], animations: { [weak self] in self?._cover.alpha = 0 }, completion: nil)
            UIViewPropertyAnimator.runningPropertyAnimator(withDuration: 0.25, delay: 0, options: [.curveEaseOut, .transitionCrossDissolve, .allowUserInteraction], animations: { [weak self] in self?._box.alpha = 0 }, completion: nil)
            UIViewPropertyAnimator.runningPropertyAnimator(withDuration: 0.3, delay: 0, options: [.curveEaseIn, .transitionCrossDissolve, .allowUserInteraction], animations: { [weak self] in self?._box.transform = .init(scaleX: 0.85, y: 0.85) }, completion: { _ in completion?() })
        }

        private func _initTitle(text: String) -> UILabel {
            let label: UILabel = .init()
            label.text = text
            label.textFont = .preferredFont(forTextStyle: .headline).bold()
            label.textColor = .label
            label.textAlignment = .center
            label.numberOfLines = 1
            label.lineBreakMode = .byTruncatingTail
            label.minimumScaleFactor = 0.25

            return label
        }
        private func _initDescription(text: String) -> UILabel {
            let label: UILabel = .init()
            label.text = text
            label.textFont = .preferredFont(forTextStyle: .caption1)
            label.textColor = .secondaryLabel
            label.textAlignment = .center
            label.numberOfLines = 3
            label.lineBreakMode = .byTruncatingTail
            label.minimumScaleFactor = 0.25

            return label
        }

        private func _add(iconView: UIView, iconSize: CGSize? = nil, progressView: UIProgressView? = nil, title: String, description: String) {
            let baseView: UIView = .init()
            baseView.add(to: self._container) {
                $0.center()
                $0.top().greaterThanOrEqual()
                $0.bottom().lessThanOrEqual()
                $0.left().greaterThanOrEqual()
                $0.right().lessThanOrEqual()
            }

            switch [title.isEmpty, description.isEmpty] {
            case [false, false]: // T, D
                let titleLabel: UILabel = self._initTitle(text: title)
                let descriptionLabel: UILabel = self._initDescription(text: description)

                iconView.add(to: baseView) {
                    $0.top()
                    $0.centerX()
                    $0.left().greaterThanOrEqual()
                    $0.right().lessThanOrEqual()
                    $0.size(iconSize)
                }

                titleLabel.add(to: baseView) { [weak iconView] in
                    $0.top().equal(to: iconView).bottom(15)
                    $0.centerX()
                    $0.left().greaterThanOrEqual()
                    $0.right().lessThanOrEqual()
                }

                descriptionLabel.add(to: baseView) { [weak titleLabel] in
                    $0.top().equal(to: titleLabel).bottom(6)
                    $0.centerX()
                    $0.left().greaterThanOrEqual()
                    $0.right().lessThanOrEqual()
                    $0.bottom()
                }

            case [false, true]: // T
                let titleLabel: UILabel = self._initTitle(text: title)

                iconView.add(to: baseView) {
                    $0.top()
                    $0.centerX()
                    $0.left().greaterThanOrEqual()
                    $0.right().lessThanOrEqual()
                    $0.size(iconSize)
                }

                titleLabel.add(to: baseView) { [weak iconView] in
                    $0.top().equal(to: iconView).bottom(20)
                    $0.centerX()
                    $0.left().greaterThanOrEqual()
                    $0.right().lessThanOrEqual()
                    $0.bottom()
                }

            case [true, false]: // D
                let descriptionLabel: UILabel = self._initDescription(text: description)
                descriptionLabel.textColor = .label

                iconView.add(to: baseView) {
                    $0.top()
                    $0.centerX()
                    $0.left().greaterThanOrEqual()
                    $0.right().lessThanOrEqual()
                    $0.size(iconSize)
                }

                descriptionLabel.add(to: baseView) { [weak iconView] in
                    $0.top().equal(to: iconView).bottom(16)
                    $0.centerX()
                    $0.left().greaterThanOrEqual()
                    $0.right().lessThanOrEqual()
                    $0.bottom()
                }

            default:
                iconView.add(to: baseView) {
                    $0.top()
                    $0.bottom()
                    $0.centerX()
                    $0.left().greaterThanOrEqual()
                    $0.right().lessThanOrEqual()
                    $0.size(iconSize)
                }
            }
        }
        private func _done(title: String, description: String) -> [CAShapeLayer] {
            let iconSize: CGSize = .init(width: 72, height: 72)
            let iconHalfSize: CGSize = .init(width: iconSize.width / 2, height: iconSize.height / 2)

            let weight: CGFloat = 4
            let angle: CGFloat = .pi / 180

            // 圓形
            let path1: UIBezierPath = .init(
                arcCenter: .init(x: iconHalfSize.width, y: iconHalfSize.height),
                radius: iconHalfSize.width - weight / 2,
                startAngle: angle * 0,
                endAngle: angle * 360,
                clockwise: false)

            // 圓形 Layer
            let layer1: CAShapeLayer = .init()
            layer1.frame       = .init(x: 0, y: 0, width: iconSize.width, height: iconSize.height)
            layer1.path        = path1.cgPath
            layer1.fillMode    = .forwards
            layer1.lineCap     = .round
            layer1.lineJoin    = .round
            layer1.fillColor   = nil
            layer1.strokeColor = UIColor.systemGreen.cgColor
            layer1.lineWidth   = weight
            layer1.strokeEnd   = 0
            layer1.position    = .init(x: iconHalfSize.width, y: iconHalfSize.height)
            layer1.anchorPoint = .init(x: 0.5, y: 0.5)
            layer1.transform   = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)

            // 打勾
            let path2: UIBezierPath = .init()
            path2.move(to: .init(x: 18, y: 37))
            path2.addLine(to: .init(x: 31, y: 51))
            path2.addLine(to: .init(x: 54, y: 23))

            // 打勾 Layer
            let layer2: CAShapeLayer = .init()
            layer2.frame       = .init(x: 0, y: 0, width: iconSize.width, height: iconSize.height)
            layer2.path        = path2.cgPath
            layer2.fillMode    = .forwards
            layer2.lineCap     = .round
            layer2.lineJoin    = .round
            layer2.fillColor   = nil
            layer2.strokeColor = UIColor.systemGreen.cgColor
            layer2.lineWidth   = 6
            layer2.strokeEnd   = 0
            layer2.position    = .init(x: iconHalfSize.width, y: iconHalfSize.width)
            layer2.anchorPoint = .init(x: 0.5, y: 0.5)

            let iconView: UIView = .init()
            iconView.layer.addSublayer(layer1)
            iconView.layer.addSublayer(layer2)

            self._add(iconView: iconView, iconSize: iconSize, title: title, description: description)

            return [layer1, layer2]
        }
        private func _fail(title: String, description: String) -> [CAShapeLayer] {
            let iconSize: CGSize = .init(width: 64, height: 56)
            let iconHalfSize: CGSize = .init(width: iconSize.width / 2, height: iconSize.height / 2)

            let path: UIBezierPath = .init()
            path.move(to: .init(x: 6, y: 6))
            path.addLine(to: .init(x: iconSize.width - 6, y: iconSize.height - 6))
            path.move(to: .init(x: iconSize.width - 6, y: 6))
            path.addLine(to: .init(x: 6, y: iconSize.height - 6))

            let layer: CAShapeLayer = .init()
            layer.frame       = .init(x: 0, y: 00, width: iconSize.width, height: iconSize.height)
            layer.path        = path.cgPath
            layer.fillMode    = .forwards
            layer.lineCap     = .round
            layer.lineJoin    = .round
            layer.fillColor   = nil
            layer.strokeColor = UIColor.systemRed.cgColor
            layer.lineWidth   = 7.0
            layer.position    = .init(x: iconHalfSize.width, y: iconHalfSize.height)
            layer.anchorPoint = .init(x: 0.5, y: 0.5)
            layer.strokeEnd   = 0

            let iconView: UIView = .init()
            iconView.layer.addSublayer(layer)

            self._add(iconView: iconView, iconSize: iconSize, title: title, description: description)
            return [layer]
        }
        private func _loading(title: String, description: String) -> [CAShapeLayer] {
            let iconView: UIActivityIndicatorView = .init()
            iconView.style = .large
            iconView.startAnimating()
            self._add(iconView: iconView, title: title, description: description)
            return []
        }
        private func _progress(title: String, description: String) -> [CAShapeLayer] {
            let iconView: OA.View.CircularProgress = .init()
            iconView.label.textColor = .secondaryLabel
            iconView.progress = 0.0

            self._progressView = iconView

            self._add(iconView: iconView, iconSize: .init(width: 92, height: 92), title: title, description: description)
            return []
        }
    }
}
