//
//  04-OA.Layout.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/23.
//

import UIKit

infix operator <-

public extension OA {
    public class Layout {
        private weak var _childView: UIView?
        private var _builders: [Builder] = []
        public var childView: UIView? { self._childView }

        internal init(childView: UIView?) {
            self._childView = childView
            print("🔴 OA.Layout \(OA.Helper.id(obj: self))")
        }

        deinit {
            print("🟢 OA.Layout \(OA.Helper.id(obj: self))")
        }

        @discardableResult public func top(_ constant: CGFloat? = nil) -> Builder {
            let builder: Builder = .init(type: .top, childView: self._childView).top(constant)
            self._builders.append(builder)
            return builder
        }
        @discardableResult public func centerY(_ constant: CGFloat? = nil) -> Builder {
            let builder: Builder = .init(type: .centerY, childView: self._childView).centerY(constant)
            self._builders.append(builder)
            return builder
        }
        @discardableResult public func bottom(_ constant: CGFloat? = nil) -> Builder {
            let builder: Builder = .init(type: .bottom, childView: self._childView).bottom(constant)
            self._builders.append(builder)
            return builder
        }
        @discardableResult public func left(_ constant: CGFloat? = nil) -> Builder {
            let builder: Builder = .init(type: .left, childView: self._childView).left(constant)
            self._builders.append(builder)
            return builder
        }
        @discardableResult public func centerX(_ constant: CGFloat? = nil) -> Builder {
            let builder: Builder = .init(type: .centerX, childView: self._childView).centerX(constant)
            self._builders.append(builder)
            return builder
        }
        @discardableResult public func right(_ constant: CGFloat? = nil) -> Builder {
            let builder: Builder = .init(type: .right, childView: self._childView).right(constant)
            self._builders.append(builder)
            return builder
        }
        @discardableResult public func width(_ constant: CGFloat? = nil) -> Builder {
            let builder: Builder = .init(type: .width, childView: self._childView).width(constant)
            self._builders.append(builder)
            return builder
        }
        @discardableResult public func height(_ constant: CGFloat? = nil) -> Builder {
            let builder: Builder = .init(type: .height, childView: self._childView).height(constant)
            self._builders.append(builder)
            return builder
        }

        @discardableResult public func fit(margin: UIEdgeInsets?) -> Builder.Group {
            guard let margin else { return .init([]) }
            return .init([self.top(margin.top), self.bottom(-margin.bottom), self.left(margin.left), self.right(-margin.right)])
        }
        @discardableResult public func fit(margin: CGFloat? = 0) -> Builder.Group {
            guard let margin else { return .init([]) }
            return .init([self.top(margin), self.bottom(-margin), self.left(margin), self.right(-margin)])
        }
        @discardableResult public func size(_ size: CGSize?) -> Builder.Group {
            guard let size else { return .init([]) }
            return .init([self.width(size.width), self.height(size.height)])
        }
        @discardableResult public func size(_ size: CGFloat?) -> Builder.Group {
            guard let size else { return .init([]) }
            return .init([self.width(size), self.height(size)])
        }
        @discardableResult public func size(width: CGFloat?, height: CGFloat?) -> Builder.Group {
            .init([self.width(width), self.height(height)])
        }
        @discardableResult public func center() -> Builder.Group { .init([self.centerX(), self.centerY()]) }

        @MainActor @discardableResult internal func _exec(parentView: UIView) -> [Constraint] {
            guard let childView = self._childView else { return [] }

            if parentView != childView {
                if !parentView.subviews.contains(childView) {
                    childView.translatesAutoresizingMaskIntoConstraints = false
                    parentView.addSubview(childView)
                }
            }

            var constraints: [Constraint] = []
            var activeConstraints: [Constraint] = []
            var deactiveConstraints: [Constraint] = []

            for builders in self._builders {
                if let constraint: Constraint = builders._exec(parentView: parentView) {
                    if builders.isActive {
                        activeConstraints.append(constraint)
                    } else {
                        deactiveConstraints.append(constraint)
                    }
                    constraints.append(constraint)
                }
            }
            self._builders.removeAll()

            NSLayoutConstraint.activate(activeConstraints)
            NSLayoutConstraint.deactivate(deactiveConstraints)

            return constraints
        }
    }
}

extension OA.Layout {
    public enum Target {
        case superview
        case superSafeArea
        case selfview
        case selfSafeArea
        case view(AnyObject?)
    }

    public class Constraint: NSLayoutConstraint {
        deinit {
//            print("🟢 OA.Layout.Constraint \(OA.Func.id(obj: self))")
        }

        private lazy var _tag: String = ""
        public var tag: String { self._tag }
        public func tag(_ tag: String) -> Self {
            self._tag = tag
            return self
        }
        public func priority(_ priority: UILayoutPriority?) -> Self {
            if let priority {
                self.priority = priority
            }
            return self
        }
    }
}
extension OA.Layout {
    public class Builder {
        private lazy var _tag: String = ""

        private lazy var _target: Target? = nil
        private lazy var _targetAttr: NSLayoutConstraint.Attribute? = nil
        private lazy var _relation: NSLayoutConstraint.Relation = .equal
        private lazy var _constant: CGFloat? = nil
        private lazy var _multiplier: CGFloat? = nil
        private lazy var _isActive: Bool = true
        private lazy var _priority: UILayoutPriority? = nil

        private weak var _childView: UIView?
        private let _type: NSLayoutConstraint.Attribute

        public var isActive: Bool { self._isActive }

        internal init(type: NSLayoutConstraint.Attribute, childView: UIView?) {
            self._type = type
            self._childView = childView
            print("🔴 OA.Layout.Builder \(OA.Helper.id(obj: self))")
        }

        deinit {
            print("🟢 OA.Layout.Builder \(OA.Helper.id(obj: self))")
        }

        @discardableResult static public func <-(l: Builder, r: Bool) -> Builder { l.isActive(r) }

        @discardableResult public func tag(_ tag: String) -> Self {
            self._tag = tag
            return self
        }

        @discardableResult public func relation(_ relation: NSLayoutConstraint.Relation) -> Self {
            self._relation = relation
            return self
        }
        @discardableResult public func target(_ target: Target? = nil) -> Self {
            self._target = target
            return self
        }

        @discardableResult public func top(_ constant: CGFloat? = nil) -> Self {
            if [.top, .centerY, .bottom].contains(self._type) {
                self._targetAttr = .top
            }
            return self.constant(constant)
        }
        @discardableResult public func centerY(_ constant: CGFloat? = nil) -> Self {
            if [.top, .centerY, .bottom].contains(self._type) {
                self._targetAttr = .centerY
            }
            return self.constant(constant)
        }
        @discardableResult public func bottom(_ constant: CGFloat? = nil) -> Self {
            if [.top, .centerY, .bottom].contains(self._type) {
                self._targetAttr = .bottom
            }
            return self.constant(constant)
        }
        @discardableResult public func left(_ constant: CGFloat? = nil) -> Self {
            if [.left, .centerX, .right].contains(self._type) {
                self._targetAttr = .left
            }
            return self.constant(constant)
        }
        @discardableResult public func centerX(_ constant: CGFloat? = nil) -> Self {
            if [.left, .centerX, .right].contains(self._type) {
                self._targetAttr = .centerX
            }
            return self.constant(constant)
        }
        @discardableResult public func right(_ constant: CGFloat? = nil) -> Self {
            if [.left, .centerX, .right].contains(self._type) {
                self._targetAttr = .right
            }
            return self.constant(constant)
        }
        @discardableResult public func width(_ constant: CGFloat? = nil) -> Self {
            if [.width, .height].contains(self._type) {
                self._targetAttr = .width
            }
            return self.constant(constant)
        }
        @discardableResult public func height(_ constant: CGFloat? = nil) -> Self {
            if [.width, .height].contains(self._type) {
                self._targetAttr = .height
            }
            return self.constant(constant)
        }

        @discardableResult public func constant(_ constant: CGFloat? = nil) -> Self {
            self._constant = constant
            return self
        }
        @discardableResult public func multiplier(_ multiplier: CGFloat? = nil) -> Self {
            self._multiplier = multiplier
            return self
        }
        @discardableResult public func isActive(_ isActive: Bool) -> Self {
            self._isActive = isActive
            return self
        }
        @discardableResult public func priority(_ priority: UILayoutPriority?) -> Self {
            self._priority = priority
            return self
        }

        @discardableResult public func equal(to target: Target? = nil) -> Self { self.relation(.equal).target(target) }
        @discardableResult public func lessThanOrEqual(to target: Target? = nil) -> Self { return self.relation(.lessThanOrEqual).target(target) }
        @discardableResult public func greaterThanOrEqual(to target: Target? = nil) -> Self { self.relation(.greaterThanOrEqual).target(target) }

        @discardableResult public func equal(to targetView: AnyObject?) -> Self { self.equal(to: .view(targetView)) }
        @discardableResult public func lessThanOrEqual(to targetView: AnyObject?) -> Self { self.lessThanOrEqual(to: .view(targetView)) }
        @discardableResult public func greaterThanOrEqual(to targetView: AnyObject?) -> Self { self.greaterThanOrEqual(to: .view(targetView)) }

        @discardableResult public func enable() -> Self { self.isActive(true) }
        @discardableResult public func disable() -> Self { self.isActive(false) }

        @MainActor private func _execTYBLXR(parentView: UIView) -> Constraint? {
            guard let childView = self._childView else { return nil }

            let attr: NSLayoutConstraint.Attribute = self._type
            let relation: NSLayoutConstraint.Relation = self._relation
            let targetAttr: NSLayoutConstraint.Attribute = self._targetAttr ?? attr
            let multiplier: CGFloat = self._multiplier ?? 1
            let constant: CGFloat = self._constant ?? 0

            let targetView: AnyObject

            if let _target = self._target {
                switch _target {
                case .superview: targetView = parentView
                case .superSafeArea: targetView = parentView.safeAreaLayoutGuide
                case .selfview: targetView = childView
                case .selfSafeArea: targetView = childView.safeAreaLayoutGuide
                case .view(let view):
                    if let view = view {
                        targetView = view
                    } else {
                        targetView = parentView
                    }
                }
            } else { targetView = parentView }

            return .init(item: childView, attribute: attr, relatedBy: relation, toItem: targetView, attribute: targetAttr, multiplier: multiplier, constant: constant).tag(self._tag).priority(self._priority)
        }
        @MainActor private func _execWidthHeight(parentView: UIView) -> Constraint? {
            guard let childView = self._childView else { return nil }

            let attr: NSLayoutConstraint.Attribute = self._type
            let relation: NSLayoutConstraint.Relation = self._relation
            let targetView: AnyObject?

            if let _target = self._target {
                switch _target {
                case .superview: targetView = parentView
                case .superSafeArea: targetView = parentView.safeAreaLayoutGuide
                case .selfview: targetView = childView
                case .selfSafeArea: targetView = childView.safeAreaLayoutGuide
                case .view(let view): targetView = view
                }
            } else { targetView = nil }

            let targetAttr: NSLayoutConstraint.Attribute = targetView != nil ? self._targetAttr ?? attr : .notAnAttribute
            let multiplier: CGFloat = self._multiplier ?? 1
            let constant: CGFloat = self._constant ?? 0

            return .init(item: childView, attribute: attr, relatedBy: relation, toItem: targetView, attribute: targetAttr, multiplier: multiplier, constant: constant).tag(self._tag).priority(self._priority)
        }
        @MainActor internal func _exec(parentView: UIView) -> Constraint? {
            switch self._type {
            case .top, .centerY, .bottom , .left, .centerX, .right: return self._execTYBLXR(parentView: parentView)
            case .width, .height: return self._execWidthHeight(parentView: parentView)
            default: return nil
            }
        }
    }
}
extension OA.Layout.Builder {
    public class Group {
        internal var _builders: [OA.Layout.Builder]

        internal init(_ builders: [OA.Layout.Builder]) {
            self._builders = builders
            print("🟢 OA.Layout.Builder.Group \(OA.Helper.id(obj: self))")
        }
        
        deinit {
            print("🔴 OA.Layout.Builder.Group \(OA.Helper.id(obj: self))")
        }

        @discardableResult static public func <-(l: Group, r: Bool) -> Group {
            return l.isActive(r)
        }
        @discardableResult public func tag(_ tag: String) -> Self {
            for builder in self._builders {
                builder.tag(tag)
            }
            return self
        }

        @discardableResult public func isActive(_ isActive: Bool) -> Self {
            for builder in self._builders {
                builder.isActive(isActive)
            }
            return self
        }
        @discardableResult public func priority(_ priority: UILayoutPriority?) -> Self {
            for builder in self._builders {
                builder.priority(priority)
            }
            return self
        }
        @discardableResult public func enable() -> Self { self.isActive(true) }
        @discardableResult public func disable() -> Self { self.isActive(false) }
    }
}

extension OA.Layout {
    public class Single {
        private weak var _childView: UIView?
        private weak var _parentView: UIView?

        init(childView: UIView, parentView: UIView) {
            self._childView = childView
            self._parentView = parentView
            print("🔴 OA.Layout.Single \(OA.Helper.id(obj: self))")
        }
        
        deinit {
            print("🟢 OA.Layout.Single \(OA.Helper.id(obj: self))")
        }

        private lazy var _tag: String = ""

        private lazy var _attr1: NSLayoutConstraint.Attribute? = nil
        private lazy var _relation: NSLayoutConstraint.Relation = .equal
        private lazy var _target: Target? = nil
        private lazy var _attr2: NSLayoutConstraint.Attribute? = nil
        private lazy var _multiplier: CGFloat? = nil
        private lazy var _constant: CGFloat? = nil
        private lazy var _priority: UILayoutPriority? = nil

        @MainActor @discardableResult static public func <-(l: Single, r: Bool) -> OA.Layout.Constraint? { l._exec(active: r) }

        @MainActor public var enable: OA.Layout.Constraint? { self._exec(active: true) }
        @MainActor public var disable: OA.Layout.Constraint? { self._exec(active: false) }

        private func _tyblxrwh(attr: NSLayoutConstraint.Attribute, constant: CGFloat? = nil) -> Self {
            if self._attr1 == nil {
                self._attr1 = attr
            } else {
                self._attr2 = attr
            }

            return self.constant(constant)
        }

        @discardableResult public func tag(_ tag: String) -> Self {
            self._tag = tag
            return self
        }

        @discardableResult public func relation(_ relation: NSLayoutConstraint.Relation) -> Self {
            self._relation = relation
            return self
        }
        @discardableResult public func target(_ target: Target? = nil) -> Self {
            self._target = target
            return self
        }

        @discardableResult public func top(_ constant: CGFloat? = nil) -> Self { self._tyblxrwh(attr: .top, constant: constant) }
        @discardableResult public func centerY(_ constant: CGFloat? = nil) -> Self { self._tyblxrwh(attr: .centerY, constant: constant) }
        @discardableResult public func bottom(_ constant: CGFloat? = nil) -> Self { self._tyblxrwh(attr: .bottom, constant: constant) }
        @discardableResult public func left(_ constant: CGFloat? = nil) -> Self { self._tyblxrwh(attr: .left, constant: constant) }
        @discardableResult public func centerX(_ constant: CGFloat? = nil) -> Self { self._tyblxrwh(attr: .centerX, constant: constant) }
        @discardableResult public func right(_ constant: CGFloat? = nil) -> Self { self._tyblxrwh(attr: .right, constant: constant) }
        @discardableResult public func width(_ constant: CGFloat? = nil) -> Self { self._tyblxrwh(attr: .width, constant: constant) }
        @discardableResult public func height(_ constant: CGFloat? = nil) -> Self { self._tyblxrwh(attr: .height, constant: constant) }

        @discardableResult public func constant(_ constant: CGFloat? = nil) -> Self {
            self._constant = constant
            return self
        }
        @discardableResult public func multiplier(_ multiplier: CGFloat? = nil) -> Self {
            self._multiplier = multiplier
            return self
        }
        @discardableResult public func priority(_ priority: UILayoutPriority?) -> Self {
            self._priority = priority
            return self
        }

        @discardableResult public func equal(to target: Target? = nil) -> Self { self.relation(.equal).target(target) }
        @discardableResult public func lessThanOrEqual(to target: Target? = nil) -> Self { return self.relation(.lessThanOrEqual).target(target) }
        @discardableResult public func greaterThanOrEqual(to target: Target? = nil) -> Self { self.relation(.greaterThanOrEqual).target(target) }

        @discardableResult public func equal(to targetView: AnyObject?) -> Self { self.equal(to: .view(targetView)) }
        @discardableResult public func lessThanOrEqual(to targetView: AnyObject?) -> Self { self.lessThanOrEqual(to: .view(targetView)) }
        @discardableResult public func greaterThanOrEqual(to targetView: AnyObject?) -> Self { self.greaterThanOrEqual(to: .view(targetView)) }

        @MainActor fileprivate func _exec(active: Bool) -> OA.Layout.Constraint? {
            guard let parentView = self._parentView else {
                return nil
            }

            let constraintMaker: OA.Layout = .init(childView: self._childView)

            let builder: Builder?
            switch self._attr1 {
            case .top: builder = constraintMaker.top()
            case .centerY: builder = constraintMaker.centerY()
            case .bottom: builder = constraintMaker.bottom()
            case .left: builder = constraintMaker.left()
            case .centerX: builder = constraintMaker.centerX()
            case .right: builder = constraintMaker.right()
            case .width: builder = constraintMaker.width()
            case .height: builder = constraintMaker.height()
            default: builder = nil
            }

            guard let builder else { return nil }

            builder
                .relation(self._relation)
                .target(self._target)

            switch self._attr2 {
            case .top: builder.top()
            case .centerY: builder.centerY()
            case .bottom: builder.bottom()
            case .left: builder.left()
            case .centerX: builder.centerX()
            case .right: builder.right()
            case .width: builder.width()
            case .height: builder.height()
            default: ()
            }

            builder
                .multiplier(self._multiplier)
                .constant(self._constant)
                .tag(self._tag)
                .priority(self._priority)
                .isActive(active)

            return constraintMaker._exec(parentView: parentView).first
        }
    }
}
