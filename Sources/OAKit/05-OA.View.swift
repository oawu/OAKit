//
//  05-OA.View.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/23.
//

import UIKit

public extension OA.View {
    public class Button: UIView, UIGestureRecognizerDelegate {
        private var _backgroundColor: UIColor?
        private var _clickBackgroundColor: UIColor?
        private let _textLabel: UILabel

        private weak var _target: AnyObject? = nil
        private lazy var _action: Selector? = nil
        private lazy var _event: UIControl.Event? = nil

        private var _isTouchMoved: Bool = false
        private var _isInside: Bool = false
        private var _isDown: Bool = false

        private weak var _layTop: OA.Layout.Constraint? = nil
        private weak var _layBottom: OA.Layout.Constraint? = nil
        private weak var _layLeft: OA.Layout.Constraint? = nil
        private weak var _layRight: OA.Layout.Constraint? = nil
        private weak var _layCenterX: OA.Layout.Constraint? = nil
        private weak var _layCenterY: OA.Layout.Constraint? = nil
        private var _padding: UIEdgeInsets
        private var _tapGesture: UILongPressGestureRecognizer? = nil
        private var _scroll: Bool = false

        public var label: UILabel { self._textLabel }

        public var padding: UIEdgeInsets {
            get { self._padding }
            set {
                self._padding = newValue

                self._layTop?.constant = self._padding.top
                self._layBottom?.constant = -self._padding.bottom
                self._layLeft?.constant = self._padding.left
                self._layRight?.constant = -self._padding.right

                self._layCenterX?.constant = self._padding.left - self._padding.right
                self._layCenterY?.constant = self._padding.top - self._padding.bottom

            }
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        public init(text: String, textColor: UIColor = .link, backgroundColor: UIColor = .clear, clickBackgroundColor: UIColor = .clear, padding: UIEdgeInsets = .zero) {
            self._backgroundColor = backgroundColor
            self._clickBackgroundColor = clickBackgroundColor

            self._textLabel = .init()
            self._padding = padding

            super.init(frame: .zero)

            self._textLabel.text = text
            self._textLabel.textColor = textColor
            self._textLabel.textAlignment = .center
            self._textLabel.textFont = .preferredFont(forTextStyle: .body)

            self._layTop = self._textLabel.add(to: self).top(self._padding.top).greaterThanOrEqual().enable
            self._layBottom = self._textLabel.add(to: self).bottom(-self._padding.bottom).lessThanOrEqual().enable
            self._layLeft = self._textLabel.add(to: self).left(self._padding.left).greaterThanOrEqual().enable
            self._layRight = self._textLabel.add(to: self).right(-self._padding.right).lessThanOrEqual().enable

            self._layCenterX = self._textLabel.add(to: self).centerX(self._padding.left - self._padding.right).enable
            self._layCenterY = self._textLabel.add(to: self).centerY(self._padding.top - self._padding.bottom).enable

            self.backgroundColor = self._backgroundColor

            let tapGesture = UILongPressGestureRecognizer(target: self, action: #selector(self._handleTap(_:)))
            tapGesture.delegate = self
            tapGesture.minimumPressDuration = 0 // 確保是立即觸發
            self.addGestureRecognizer(tapGesture)
            self._tapGesture = tapGesture

            let panGesture: UIPanGestureRecognizer = .init(target: self, action: #selector(self._handlePan(_:)))
            panGesture.delegate = self
            self.addGestureRecognizer(panGesture)
            
            print("🔴 OA.View.Button \(OA.Helper.id(obj: self))")
        }
        deinit {
            print("🟢 OA.View.Button \(OA.Helper.id(obj: self))")
        }

        public override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            self._scroll = gestureRecognizer != self._tapGesture
            return true
        }

        @discardableResult public func clips(_ clips: Bool) -> Self {
            self.clipsToBounds = clips
            return self
        }
        @discardableResult public func corner(radius: CGFloat) -> Self {
            self.layer.cornerRadius = radius
            return self
        }
        @discardableResult public func padding(top: CGFloat? = nil, bottom: CGFloat? = nil, left: CGFloat? = nil, right: CGFloat? = nil) -> Self {
            self.padding = .init(
                top: top ?? self.padding.top,
                left: left ?? self.padding.left,
                bottom: bottom ?? self.padding.bottom,
                right: right ?? self.padding.right)
            return self
        }

        @discardableResult public func background(color: UIColor) -> Self {
            self._backgroundColor = color
            if !self._isDown || !self._isInside {
                self.backgroundColor = color
            }
            return self
        }
        @discardableResult public func background(clickColor color: UIColor) -> Self {
            self._clickBackgroundColor = color
            if self._isDown && self._isInside {
                self._clickBackgroundColor = color
            }
            return self
        }
        @discardableResult public func padding(_ val: CGFloat) -> Self {
            self.padding = .init(top: val, left: val, bottom: val, right: val)
            return self
        }

        public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { true }

        @objc private func _handlePan(_ gesture: UIPanGestureRecognizer) {
            guard self._isDown else { return }

            let location = gesture.location(in: self)

            if !self.bounds.contains(location) {
                self._isInside = false
                self.backgroundColor = self._backgroundColor
            } else {
                self._isInside = true
                self.backgroundColor = self._clickBackgroundColor // 還在範圍內變色
            }
        }

        @objc private func _handleTap(_ gesture: UILongPressGestureRecognizer) {
            switch gesture.state {

            case .began:
                self.backgroundColor = self._clickBackgroundColor
                self._isDown = true
                self._isInside = true

            case .ended, .cancelled:
                self._isDown = false
                self.backgroundColor = self._backgroundColor

                if let target = self._target,
                   let action = self._action,
                   let event = self._event, event == .touchUpInside, self._isInside, !self._scroll {
                    _ = target.perform(action, with: self)
                }

            default:
                break
            }
        }

        @discardableResult public func add(target: AnyObject, action: Selector, for event: UIControl.Event) -> Self {
            self._target = target
            self._action = action
            self._event = event
            return self
        }
    }

    public class CircularProgress: UIView {
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        private var _size: CGSize
        private var _width: CGFloat
        private let _trackLayer: CAShapeLayer
        private let _progressLayer: CAShapeLayer
        private let _label: UILabel

        public var progress: CGFloat {
            get { self._progressLayer.strokeEnd }
            set {
                self._progressLayer.strokeEnd = newValue
                self._label.text = "\(String(format: "%.0f", newValue * 100))%"
            }
        }

        public var width: CGFloat {
            get { self._width }
            set {
                self._width = newValue
                self._draw()
            }
        }

        public var trackColor: UIColor {
            set { self._trackLayer.strokeColor = newValue.cgColor }
            get {
                if let cgColor = self._trackLayer.strokeColor { return .init(cgColor: cgColor) }
                return .tertiarySystemFill
            }
        }

        public var progressColor: UIColor {
            set { self._progressLayer.strokeColor = newValue.cgColor }
            get {
                if let cgColor = self._progressLayer.strokeColor { return .init(cgColor: cgColor) }
                return .quaternarySystemFill
            }
        }

        public var label: UILabel { self._label }

        public var padding: CGFloat {
            get { self._padding }
            set {
                self._padding = newValue
                self._draw()
            }
        }

        private var _padding: CGFloat = 0
        private var _layLabelTop: OA.Layout.Constraint?
        private var _layLabelBottom: OA.Layout.Constraint?
        private var _layLabelLeft: OA.Layout.Constraint?
        private var _layLabelRight: OA.Layout.Constraint?

        public init(progress: CGFloat = 0, trackColor: UIColor = .tertiarySystemFill, progressColor: UIColor = .link, width: CGFloat = 8) {
            self._size = .zero
            self._width = width
            self._trackLayer = .init()
            self._progressLayer = .init()
            self._label = .init()

            super.init(frame: .zero)

            self.clipsToBounds = true

            self._label.text = "\(String(format: "%.0f", progress))%"
            self._label.textColor = .label
            self._label.textAlignment = .center
            self._label.textFont = .preferredFont(forTextStyle: .body)
            self._label.numberOfLines = 1
            self._label.lineBreakMode = .byTruncatingTail
            self._label.add(to: self) { $0.center() }
            self._layLabelTop = self._label.add(to: self).top().greaterThanOrEqual().enable
            self._layLabelBottom = self._label.add(to: self).bottom().lessThanOrEqual().enable
            self._layLabelLeft = self._label.add(to: self).left().greaterThanOrEqual().enable
            self._layLabelRight = self._label.add(to: self).right().lessThanOrEqual().enable

            self._trackLayer.fillMode    = .forwards
            self._trackLayer.lineCap     = .round
            self._trackLayer.lineJoin    = .round
            self._trackLayer.fillColor   = nil
            self._trackLayer.strokeColor = trackColor.cgColor
            self._trackLayer.anchorPoint = .init(x: 0.5, y: 0.5)
            self._trackLayer.strokeEnd   = 1
            self._trackLayer.transform   = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)
            self.layer.addSublayer(self._trackLayer)

            self._progressLayer.fillMode    = .forwards
            self._progressLayer.lineCap     = .round
            self._progressLayer.lineJoin    = .round
            self._progressLayer.fillColor   = nil
            self._progressLayer.strokeColor = progressColor.cgColor
            self._progressLayer.anchorPoint = .init(x: 0.5, y: 0.5)
            self._progressLayer.strokeEnd   = progress
            self._progressLayer.transform   = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)

            self.layer.addSublayer(self._progressLayer)
            print("🔴 OA.View.CircularProgress \(OA.Helper.id(obj: self))")
        }

        deinit {
            print("🟢 OA.View.CircularProgress \(OA.Helper.id(obj: self))")
        }

        private func _draw() {
            let angle: CGFloat = .pi / 180

            let size: CGSize = self._size

            let diameter: CGFloat = min(self._size.width, self._size.height)
            let radius: CGFloat = diameter / 2
            let widthTrack: CGFloat = self._width
            let widthProgress: CGFloat = self._width - self._padding * 2

            let tmpVertical: CGFloat = (size.height - diameter) / 2 + 1 + widthTrack
            let tmpHorizontal: CGFloat = (size.width - diameter) / 2 + 1 + widthTrack

            self._layLabelTop?.constant = tmpVertical
            self._layLabelBottom?.constant = -tmpVertical
            self._layLabelLeft?.constant = tmpHorizontal
            self._layLabelRight?.constant = -tmpHorizontal

            let bezierPath: UIBezierPath = .init(arcCenter: .init(x: radius, y: radius), radius: radius - width / 2 - 1, startAngle: angle * 0, endAngle: angle * 360, clockwise: true)

            CATransaction.begin()
            CATransaction.setDisableActions(true)
            self._trackLayer.frame          = .init(x: 0, y: 0, width: diameter, height: diameter)
            self._trackLayer.path           = bezierPath.cgPath
            self._trackLayer.lineWidth      = widthTrack
            self._trackLayer.position       = .init(x: (size.width - diameter) / 2 + radius, y: (size.height - diameter) / 2 + radius)

            self._progressLayer.frame       = .init(x: 0, y: 0, width: diameter, height: diameter)
            self._progressLayer.path        = bezierPath.cgPath
            self._progressLayer.lineWidth   = widthProgress
            self._progressLayer.position    = .init(x: (size.width - diameter) / 2 + radius, y: (size.height - diameter) / 2 + radius)
            CATransaction.commit()
        }

        public override func draw(_ rect: CGRect) {
            if self._size == rect.size { return }
            self._size = rect.size
            self._draw()
        }

        public override func layoutSubviews() {
            super.layoutSubviews()
            if self._size == self.frame.size { return }
            self._size = self.frame.size
            self._draw()
        }
    }
}

