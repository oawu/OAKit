//
//  06-OA.UI.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/23.
//

import UIKit

public extension OA.UI {

    @MainActor
    class State<T: Sendable> {
        private var _value: T
        private var _observerMap: [UUID: @MainActor (T) -> ()]

        public init (value: T) {
            self._value = value
            self._observerMap = [:]
            print("🔴 OA.UI.State \(OA.Helper.id(obj: self))")
        }

        deinit {
            print("🟢 OA.UI.State \(OA.Helper.id(obj: self))")
        }

        public var value: T {
            get {
                self._value
            }
            set {
                self.update(newValue)
            }
        }

        @discardableResult public func update(_ newValue: T, queue: DispatchQueue? = nil) -> Self {
            self._value = newValue
            self._execOn(queue: queue)
            return self
        }

        private func _execOn(queue: DispatchQueue?) {
            let value = self._value
            if let queue {
                for observer in self._observerMap.values {
                    queue.async(execute: {
                        Task { @MainActor in
                            observer(value)
                        }
                    })
                }
            } else {
                for observer in self._observerMap.values {
                    observer(value)
                }
            }
        }
        @discardableResult public func on(_ on: @escaping @MainActor (T) -> ()) -> UUID {
            let id: UUID = .init()
            self._observerMap[id] = on
            return id
        }

        @discardableResult public func off(uuid: UUID?) -> Self {
            guard let uuid else { return self }
            self._observerMap.removeValue(forKey: uuid)
            return self
        }
    }

    @MainActor
    class StateManager<T: Sendable> {
        private var _state: State<T>
        private var _uuid: UUID

        public var value: T { self._state.value }
        public var uuid: UUID {
            get { self._uuid }
            set { self._uuid = newValue }
        }

        public var state: State<T> {
            get { self._state }
            set {
                self._state.off(uuid: self._uuid)
                self._state = newValue
            }
        }

        public init(value: T) {
            self._state = .init(value: value)
            self._uuid = self._state.on { _ in }
            print("🔴 OA.UI.StateManager \(OA.Helper.id(obj: self))")
        }

        deinit {
            let state = self._state
            let uuid = self._uuid
            Task { @MainActor in
                state.off(uuid: uuid)
            }
            print("🟢 OA.UI.StateManager \(OA.Helper.id(obj: self))")
        }
    }

    @resultBuilder
    struct ViewResultBuilder {
        @MainActor
        public static func buildBlock(_ components: Any...) -> [View] {
            var views: [View] = []
            for component in components {
                if let component = component as? [UIView?] {
                    for _component in component {
                        if let _component {
                            views.append(.init(ui: _component))
                        }
                    }
                } else if let component = component as? [UIView] {
                    for _component in component {
                        views.append(.init(ui: _component))
                    }
                } else if let component = component as? [View?] {
                    for _component in component {
                        if let _component {
                            views.append(_component)
                        }
                    }
                }  else if let component = component as? [View] {
                    for _component in component {
                        views.append(_component)
                    }
                } else if let component = component as? UIView {
                    views.append(.init(ui: component))
                } else if let component = component as? View {
                    views.append(component)
                }
            }
            return views
        }
        @MainActor
        public static func buildBlock(_ components: Any?...) -> [View] {
            var views: [View] = []
            for component in components {
                if let component {
                    if let component = component as? [UIView?] {
                        for _component in component {
                            if let _component {
                                views.append(.init(ui: _component))
                            }
                        }
                    } else if let component = component as? [UIView] {
                        for _component in component {
                            views.append(.init(ui: _component))
                        }
                    } else if let component = component as? [View?] {
                        for _component in component {
                            if let _component {
                                views.append(_component)
                            }
                        }
                    }  else if let component = component as? [View] {
                        for _component in component {
                            views.append(_component)
                        }
                    } else if let component = component as? UIView {
                        views.append(.init(ui: component))
                    } else if let component = component as? View {
                        views.append(component)
                    }
                }
            }
            return views
        }
        @MainActor
        public static func buildOptional(_ component: [Any]?) -> [View] {
            var views: [View] = []
            for component in component ?? [] {
                if let component = component as? UIView {
                    views.append(.init(ui: component))
                } else if let component = component as? View {
                    views.append(component)
                }
            }
            return views
        }
        @MainActor
        public static func buildEither(first component: [Any]) -> [View] {
            var views: [View] = []
            for component in component {
                if let component = component as? UIView {
                    views.append(.init(ui: component))
                } else if let component = component as? View {
                    views.append(component)
                }
            }
            return views
        }
        @MainActor
        public static func buildEither(second component: [Any]) -> [View] {
            var views: [View] = []
            for component in component {
                if let component = component as? UIView {
                    views.append(.init(ui: component))
                } else if let component = component as? View {
                    views.append(component)
                }
            }
            return views
        }
        @MainActor
        public static func buildArray(_ components: [[Any]]) -> [View] {
            var views: [View] = []
            for component in components.flatMap({ $0 }) {
                if let component = component as? UIView {
                    views.append(.init(ui: component))
                } else if let component = component as? View {
                    views.append(component)
                }
            }
            return views
        }
    }

    struct Border : Sendable {
        public var width: CGFloat
        public var color: UIColor
        public static let zero: Border = .init(width: 0, color: .clear)
        public init(width: CGFloat, color: UIColor) {
            self.width = width
            self.color = color
        }
    }

    struct Display : Sendable {
        private let _visible: Bool
        private let _animated: Bool
        private let _completion: (@Sendable () -> ())?

        public var visible: Bool { self._visible }
        public var animated: Bool { self._animated }
        public var completion: (() -> ())? { self._completion }

        public init(visible: Bool, animated: Bool = false, completion: (@Sendable () -> ())? = nil) {
            self._visible = visible
            self._animated = animated
            self._completion = completion
        }

        public static let hide: Display = .init(visible: false, animated: false, completion: nil)
        public static let show: Display = .init(visible: true, animated: false, completion: nil)
    }
}

public extension OA.UI {
    class View {
        private let _frameView: UIView
        private let _bodyView: UIView
        private weak var _parentStack: Stack?

        private let _marginStateManager: StateManager<UIEdgeInsets>
        private let _borderStateManager: StateManager<Border>
        private let _bgColorStateManager: StateManager<UIColor>
        private let _displayStateManager: StateManager<Display>
        private let _widthStateManager: StateManager<CGFloat?>
        private let _heightStateManager: StateManager<CGFloat?>

        private let _marginLayoutTop: OA.Layout.Constraint?
        private let _marginLayoutCenterY: OA.Layout.Constraint?
        private let _marginLayoutBottom: OA.Layout.Constraint?
        private let _marginLayoutLeft: OA.Layout.Constraint?
        private let _marginLayoutCenterX: OA.Layout.Constraint?
        private let _marginLayoutRight: OA.Layout.Constraint?

        private let _widthLayout: OA.Layout.Constraint?
        private let _heightLayout: OA.Layout.Constraint?

        private let _displayLayoutHeight: OA.Layout.Constraint?
        private let _displayLayoutWidth: OA.Layout.Constraint?

        private lazy var _displayAnimator: UIViewPropertyAnimator? = nil
        private lazy var _displayStatus: Int8 = 1 // 1 顯示 2 正在顯示 | -1 隱藏 -2 正在隱藏

        fileprivate var frameView: UIView { self._frameView }
        public var bodyView: UIView { self._bodyView }

        @MainActor
        public var parentStack: Stack? {
            get { self._parentStack }
            set {
                self._parentStack = newValue

                guard let newValue else {
                    self._refreshWidth()
                    self._refreshHeight()
                    return
                }

                switch newValue.direction {
                case .vertical: self._refreshWidth()
                case .horizontal: self._refreshHeight()
                }
            }
        }

        @MainActor
        public init(ui bodyView: UIView = .init()) {
            self._frameView = .init()
            self._bodyView = bodyView
            self._parentStack = nil

            self._marginStateManager = .init(value: .zero)
            self._borderStateManager = .init(value: .zero)
            self._bgColorStateManager = .init(value: .clear)
            self._displayStateManager = .init(value: .show)
            self._widthStateManager = .init(value: nil)
            self._heightStateManager = .init(value: nil)

            self._marginLayoutTop = self._bodyView.add(to: self._frameView).top().enable
            self._marginLayoutCenterY = self._bodyView.add(to: self._frameView).centerY().enable
            self._marginLayoutBottom = self._bodyView.add(to: self._frameView).bottom().enable
            self._marginLayoutLeft = self._bodyView.add(to: self._frameView).left().enable
            self._marginLayoutCenterX = self._bodyView.add(to: self._frameView).centerX().enable
            self._marginLayoutRight = self._bodyView.add(to: self._frameView).right().enable

            self._displayLayoutWidth = self._frameView.add(to: self._frameView).width().disable
            self._displayLayoutHeight = self._frameView.add(to: self._frameView).height().disable
            self._widthLayout = self._bodyView.add(to: self._frameView).width().disable
            self._heightLayout = self._bodyView.add(to: self._frameView).height().disable

            self._frameView.clipsToBounds = true

            self._refreshMargin()
            self._refreshBorder()
            self._refreshBgColor()
            self._refreshDisplay()
            self._refreshHeight()
            self._refreshWidth()
            print("🔴 OA.UI.View \(OA.Helper.id(obj: self))")
        }

        deinit {
            Task { @MainActor [bodyView = self._bodyView, frameView = self._frameView] in
                bodyView.remove()
                frameView.remove()
            }
            print("🟢 OA.UI.View \(OA.Helper.id(obj: self))")
        }

        @MainActor
        @discardableResult public func add(to parentView: UIView, _ closure: (OA.Layout) -> () = { _ in }) -> Self {
            self._frameView.add(to: parentView, closure)
            return self
        }
        @MainActor
        @discardableResult public func margin(_ state: State<UIEdgeInsets>) -> Self {
            self._marginStateManager.state = state
            self._refreshMargin()
            self._marginStateManager.uuid = state.on { [weak self] _ in self?._refreshMargin() }
            return self
        }
        @MainActor
        @discardableResult public func border(_ state: State<Border>) -> Self {
            self._borderStateManager.state = state
            self._refreshBorder()
            self._borderStateManager.uuid = state.on { [weak self] _ in self?._refreshBorder() }
            return self
        }
        @MainActor
        @discardableResult public func background(color state: State<UIColor>) -> Self {
            self._bgColorStateManager.state = state
            self._refreshBgColor()
            self._bgColorStateManager.uuid = state.on { [weak self] _ in self?._refreshBgColor() }
            return self
        }
        @MainActor
        @discardableResult public func width(_ state: State<CGFloat?>) -> Self {
            self._widthStateManager.state = state
            self._refreshWidth()
            self._widthStateManager.uuid = state.on { [weak self] _ in self?._refreshWidth() }
            return self
        }
        @MainActor
        @discardableResult public func height(_ state: State<CGFloat?>) -> Self {
            self._heightStateManager.state = state
            self._refreshHeight()
            self._heightStateManager.uuid = state.on { [weak self] _ in self?._refreshHeight() }
            return self
        }
        @MainActor
        @discardableResult public func display(_ state: State<Display>) -> Self {
            self._displayStateManager.state = state
            self._refreshDisplay()
            self._displayStateManager.uuid = state.on { [weak self] _ in self?._refreshDisplay() }
            return self
        }

        @MainActor
        private func _refreshMargin() {
            self._marginLayoutTop?.constant = self._marginStateManager.value.top
            self._marginLayoutCenterY?.constant = (self._marginStateManager.value.top - self._marginStateManager.value.bottom) / 2
            self._marginLayoutBottom?.constant = -self._marginStateManager.value.bottom

            self._marginLayoutLeft?.constant = self._marginStateManager.value.left
            self._marginLayoutCenterX?.constant = (self._marginStateManager.value.left - self._marginStateManager.value.right) / 2
            self._marginLayoutRight?.constant = -self._marginStateManager.value.right
        }
        @MainActor
        private func _refreshBorder() {
            self._bodyView.border(width: self._borderStateManager.value.width, color: self._borderStateManager.value.color)
        }
        @MainActor
        private func _refreshBgColor() {
            self._bodyView.backgroundColor = self._bgColorStateManager.value
        }
        @MainActor
        private func _refreshDisplay() {
            let value: Display = self._displayStateManager.value

            self._displayAnimator?.stopAnimation(true)

            let hideConstraint: [OA.Layout.Constraint]
            let showConstraint: [OA.Layout.Constraint]

            switch self._parentStack?.direction ?? .vertical {
            case .vertical:
                hideConstraint = [self._displayLayoutHeight].compactMap { $0 }
                showConstraint = [self._marginLayoutTop, self._marginLayoutBottom].compactMap { $0 }

            case .horizontal:
                hideConstraint = [self._displayLayoutWidth].compactMap { $0 }
                showConstraint = [self._marginLayoutLeft, self._marginLayoutRight].compactMap { $0 }
            }

            guard value.animated else {
                if value.visible {
                    NSLayoutConstraint.deactivate(hideConstraint)
                    NSLayoutConstraint.activate(showConstraint)
                    self._frameView.alpha = 1
                    self._displayStatus = 1
                } else {
                    self._frameView.alpha = 0
                    NSLayoutConstraint.deactivate(showConstraint)
                    NSLayoutConstraint.activate(hideConstraint)
                    self._displayStatus = -1
                }
                value.completion?()
                return
            }

            self._displayAnimator = UIViewPropertyAnimator.runningPropertyAnimator(
                withDuration: 0.25,
                delay: 0,
                options: [.curveEaseOut, .transitionCrossDissolve, .allowUserInteraction],
                animations: { [weak self] in
                    guard let self else { return }

                    if value.visible {
                        self._displayStatus = 2
                        NSLayoutConstraint.deactivate(hideConstraint)
                        NSLayoutConstraint.activate(showConstraint)
                        self._frameView.alpha = 1
                    } else {
                        self._displayStatus = -2
                        self._frameView.alpha = 0
                        NSLayoutConstraint.deactivate(showConstraint)
                        NSLayoutConstraint.activate(hideConstraint)
                    }

                    self._frameView.superview?.layoutIfNeeded()
                    self._parentStack?.frameView.superview?.layoutIfNeeded()
            }, completion: { [weak self] _ in
                guard let self else { return }
                self._displayStatus = value.visible ? 1 : -1
                value.completion?()
            })
        }
        @MainActor
        private func _refreshHeight() {
            guard let layout = self._heightLayout else { return }

            if let parentStack = self._parentStack, parentStack.direction == .horizontal {
                NSLayoutConstraint.deactivate([layout])
                layout.constant = 0
                return
            }

            if let value = self._heightStateManager.value {
                layout.constant = value
                NSLayoutConstraint.activate([layout])
            } else {
                NSLayoutConstraint.deactivate([layout])
                layout.constant = 0
            }
        }
        @MainActor
        private func _refreshWidth() {
            guard let layout = self._widthLayout else { return }

            if let parentStack = self._parentStack, parentStack.direction == .vertical {
                NSLayoutConstraint.deactivate([layout])
                layout.constant = 0
                return
            }

            if let value = self._widthStateManager.value {
                layout.constant = value
                NSLayoutConstraint.activate([layout])
            } else {
                NSLayoutConstraint.deactivate([layout])
                layout.constant = 0
            }
        }

        // =============================
        @MainActor
        @discardableResult public func margin(top: CGFloat = 0, left: CGFloat = 0, bottom: CGFloat = 0, right: CGFloat = 0) -> Self { self.margin(.init(value: .init(top: top, left: left, bottom: bottom, right: right))) }
        @MainActor
        @discardableResult public func margin(_ val: CGFloat) -> Self { self.margin(.init(value: .init(top: val, left: val, bottom: val, right: val))) }
        @MainActor
        @discardableResult public func border(_ border: Border) -> Self { self.border(.init(value: border)) }
        @MainActor
        @discardableResult public func border(width: CGFloat = 0, color: UIColor = .clear) -> Self { self.border(.init(value: .init(width: width, color: color))) }
        @MainActor
        @discardableResult public func display(_ display: Display) -> Self { self.display(.init(value: display)) }
        @MainActor
        @discardableResult public func display(_ visible: Bool, animated: Bool = false, completion: (@Sendable () -> ())? = nil) -> Self { self.display(.init(value: .init(visible: visible, animated: animated, completion: completion))) }
        @MainActor
        @discardableResult public func background(color: UIColor = .clear) -> Self { self.background(color: .init(value: color)) }
        @MainActor
        @discardableResult public func width(_ width: CGFloat? = nil) -> Self { self.width(.init(value: width)) }
        @MainActor
        @discardableResult public func height(_ height: CGFloat? = nil) -> Self { self.height(.init(value: height)) }
        // =============================
    }
}

public extension OA.UI {
    class Stack: OA.UI.View {
        private let _containerView: UIView
        private let _direction: OA.UI.Stack.Direction
        private let _paddingStateManager: StateManager<UIEdgeInsets>

        private let _paddingLayoutTop: OA.Layout.Constraint?
        private let _paddingLayoutBottom: OA.Layout.Constraint?
        private let _paddingLayoutLeft: OA.Layout.Constraint?
        private let _paddingLayoutRight: OA.Layout.Constraint?
        private let _containerLayoutX: OA.Layout.Constraint?
        private let _containerLayoutY: OA.Layout.Constraint?

        private var _viewInfos: [OA.UI.Stack.ViewInfo]

        fileprivate var containerView: UIView { self._containerView }
        fileprivate var direction: OA.UI.Stack.Direction { self._direction }

        @MainActor
        public init(direction: OA.UI.Stack.Direction, ui bodyView: UIView = .init(), @ViewResultBuilder closure: (() -> [View]) = { [] }) {
            self._direction = direction

            let containerView: UIView = .init()

            self._containerView = containerView
            self._viewInfos = []
            self._paddingStateManager = .init(value: .zero)

            self._paddingLayoutTop = self._containerView.add(to: bodyView).top().enable
            self._paddingLayoutBottom = self._containerView.add(to: bodyView).bottom().enable
            self._paddingLayoutLeft = self._containerView.add(to: bodyView).left().enable
            self._paddingLayoutRight = self._containerView.add(to: bodyView).right().enable

            self._containerLayoutX = bodyView is UIScrollView && direction == .vertical ? self._containerView.add(to: bodyView).centerX().enable : nil
            self._containerLayoutY = bodyView is UIScrollView && direction == .horizontal ? self._containerView.add(to: bodyView).centerY().enable : nil

            super.init(ui: bodyView)

            self._refreshPadding()

            self._containerView.removeSubviews()

            switch self._direction {
            case .vertical: self._bindVertical(viewInfos: closure().map { .init(view: $0) }, at: self._viewInfos.count)
            case .horizontal: self._bindHorizontal(viewInfos: closure().map { .init(view: $0) }, at: self._viewInfos.count)
            }
            print("🔴 OA.UI.Stack \(OA.Helper.id(obj: self))")
        }
        
        deinit {
            Task { @MainActor [containerView = self._containerView] in
                containerView.remove()
            }
            print("🟢 OA.UI.Stack \(OA.Helper.id(obj: self))")
        }

        @MainActor
        @discardableResult public func padding(_ state: State<UIEdgeInsets>) -> Self {
            self._paddingStateManager.state = state
            self._refreshPadding()
            self._paddingStateManager.uuid = state.on { [weak self] _ in self?._refreshPadding() }
            return self
        }

        // =============================
        @MainActor
        @discardableResult public func padding(top: CGFloat = 0, left: CGFloat = 0, bottom: CGFloat = 0, right: CGFloat = 0) -> Self { self.padding(.init(value: .init(top: top, left: left, bottom: bottom, right: right))) }
        @MainActor
        @discardableResult public func padding(_ val: CGFloat) -> Self { self.padding(.init(value: .init(top: val, left: val, bottom: val, right: val))) }
        // =============================

        @MainActor
        private func _refreshPadding() {
            self._paddingLayoutTop?.constant = self._paddingStateManager.value.top
            self._paddingLayoutBottom?.constant = -self._paddingStateManager.value.bottom
            self._paddingLayoutLeft?.constant = self._paddingStateManager.value.left
            self._paddingLayoutRight?.constant = -self._paddingStateManager.value.right

            guard bodyView is UIScrollView else {
                return
            }

            switch direction {
            case .vertical:
                self._containerLayoutX?.constant = (self._paddingStateManager.value.left - self._paddingStateManager.value.right) / 2

            case .horizontal:
                self._containerLayoutX?.constant = (self._paddingStateManager.value.top - self._paddingStateManager.value.bottom) / 2
            }
        }

        @MainActor
        @discardableResult public func push(@ViewResultBuilder closure: (() -> [View]) = { [] }) -> Self {
            switch self._direction {
            case .vertical: return self._bindVertical(viewInfos: closure().map { .init(view: $0) }, at: self._viewInfos.count)
            case .horizontal: return self._bindHorizontal(viewInfos: closure().map { .init(view: $0) }, at: self._viewInfos.count)
            }
        }
        @MainActor
        @discardableResult public func unshift(@ViewResultBuilder closure: (() -> [View]) = { [] }) -> Self {
            switch self._direction {
            case .vertical: return self._bindVertical(viewInfos: closure().map { .init(view: $0) }, at: 0)
            case .horizontal: return self._bindHorizontal(viewInfos: closure().map { .init(view: $0) }, at: 0)
            }
        }
        @MainActor
        @discardableResult public func insert(at: Int, @ViewResultBuilder closure: (() -> [View]) = { [] }) -> Self {
            guard at >= 0 && at <= self._viewInfos.count else { return self }

            switch self._direction {
            case .vertical: return self._bindVertical(viewInfos: closure().map { .init(view: $0) }, at: at)
            case .horizontal: return self._bindHorizontal(viewInfos: closure().map { .init(view: $0) }, at: at)
            }
        }
        @MainActor
        @discardableResult public func shift() -> View? {
            switch self._direction {
            case .vertical: return self._unbindVertical(at: 0)
            case .horizontal: return self._unbindHorizontal(at: 0)
            }
        }
        @MainActor
        @discardableResult public func pop() -> View? {
            switch self._direction {
            case .vertical: return self._unbindVertical(at: self._viewInfos.count - 1)
            case .horizontal: return self._unbindHorizontal(at: self._viewInfos.count - 1)
            }
        }
        @MainActor
        @discardableResult public func remove(at: Int) -> View? {
            guard at >= 0 && at < self._viewInfos.count else { return nil }

            switch self._direction {
            case .vertical: return self._unbindVertical(at: at)
            case .horizontal: return self._unbindHorizontal(at: at)
            }
        }
        @MainActor
        @discardableResult public func clean() -> [View] {

            if self._viewInfos.isEmpty { return [] }

            let views: [View] = self._viewInfos.map {
                $0.parentStack = nil
                return $0.view
            }

            self._viewInfos.removeAll()

            return views
        }

        @MainActor
        @discardableResult private func _bindVertical(viewInfos: [ViewInfo], at: Int) -> Self {
            let idx = at > 0 ? at > self._viewInfos.count ? self._viewInfos.count : at : 0

            weak var prevViewInfo: ViewInfo? = idx > 0 ? self._viewInfos[idx - 1] : nil
            let nextViewInfo: ViewInfo? = idx < self._viewInfos.count ? self._viewInfos[idx] : nil

            prevViewInfo?.removeLayBottom()
            nextViewInfo?.removeLayTop()

            for (i, viewInfo) in viewInfos.enumerated() {
                viewInfo.parentStack = self
                self._viewInfos.insert(viewInfo, at: idx + i)

                if let prevViewInfo {
                    viewInfo.layoutTop = viewInfo.add?.top().equal(to: prevViewInfo.view.frameView).bottom().enable
                } else {
                    viewInfo.layoutTop = viewInfo.add?.top().enable
                }

                viewInfo.layoutLeft = viewInfo.add?.left().enable
                viewInfo.layoutRight = viewInfo.add?.right().enable

                prevViewInfo = viewInfo
            }

            if let prevViewInfo {
                if let nextViewInfo {
                    nextViewInfo.layoutTop = nextViewInfo.add?.top().equal(to: prevViewInfo.view.frameView).bottom().enable
                } else {
                    prevViewInfo.layoutBottom = prevViewInfo.add?.bottom().enable
                }
            } else if let nextViewInfo {
                nextViewInfo.layoutTop = nextViewInfo.add?.top().enable
            }
            return self
        }
        @MainActor
        @discardableResult private func _bindHorizontal(viewInfos: [ViewInfo], at: Int) -> Self {
            let idx = at > 0 ? at > self._viewInfos.count ? self._viewInfos.count : at : 0

            weak var prevViewInfo: ViewInfo? = idx > 0 ? self._viewInfos[idx - 1] : nil
            let nextViewInfo: ViewInfo? = idx < self._viewInfos.count ? self._viewInfos[idx] : nil

            prevViewInfo?.removeLayRight()
            nextViewInfo?.removeLayLeft()

            for (i, viewInfo) in viewInfos.enumerated() {
                viewInfo.parentStack = self
                self._viewInfos.insert(viewInfo, at: idx + i)

                if let prevViewInfo {
                    viewInfo.layoutLeft = viewInfo.add?.left().equal(to: prevViewInfo.view.frameView).right().enable
                } else {
                    viewInfo.layoutLeft = viewInfo.add?.left().enable
                }
                viewInfo.layoutTop = viewInfo.add?.top().enable
                viewInfo.layoutBottom = viewInfo.add?.bottom().enable

                prevViewInfo = viewInfo
            }

            if let prevViewInfo {
                if let nextViewInfo {
                    nextViewInfo.layoutLeft = nextViewInfo.add?.left().equal(to: prevViewInfo.view.frameView).right().enable
                } else {
                    prevViewInfo.layoutRight = prevViewInfo.add?.right().enable
                }
            } else if let nextViewInfo {
                nextViewInfo.layoutLeft = nextViewInfo.add?.left().enable
            }
            return self
        }
        @MainActor
        @discardableResult private func _unbindVertical(at: Int) -> View? {
            if self._viewInfos.isEmpty || at >= self._viewInfos.count || at < 0 {
                return nil
            }
            let idx = at > 0 ? at >= self._viewInfos.count ? self._viewInfos.count - 1 : at : 0

            let prevViewInfo: ViewInfo? = idx > 0 ? self._viewInfos[idx - 1] : nil
            let viewInfo: ViewInfo = self._viewInfos.remove(at: idx)
            let nextViewInfo: ViewInfo? = idx < self._viewInfos.count ? self._viewInfos[idx] : nil

            viewInfo.parentStack = nil

            if let nextViewInfo {
                nextViewInfo.removeLayTop()

                if let prevViewInfo {
                    nextViewInfo.layoutTop = nextViewInfo.add?.top().equal(to: prevViewInfo.view.frameView).bottom().enable
                } else {
                    nextViewInfo.layoutTop = nextViewInfo.add?.top().enable
                }
            } else if let prevViewInfo {
                prevViewInfo.removeLayBottom()
                prevViewInfo.layoutBottom = prevViewInfo.add?.bottom().enable
            }

            return viewInfo.view
        }
        @MainActor
        @discardableResult private func _unbindHorizontal(at: Int) -> View? {
            if self._viewInfos.isEmpty || at >= self._viewInfos.count || at < 0 {
                return nil
            }
            let idx = at > 0 ? at >= self._viewInfos.count ? self._viewInfos.count - 1 : at : 0

            let prevViewInfo: ViewInfo? = idx > 0 ? self._viewInfos[idx - 1] : nil
            let viewInfo: ViewInfo = self._viewInfos.remove(at: idx)
            let nextViewInfo: ViewInfo? = idx < self._viewInfos.count ? self._viewInfos[idx] : nil

            viewInfo.parentStack = nil

            if let nextViewInfo {
                nextViewInfo.removeLayLeft()

                if let prevViewInfo {
                    nextViewInfo.layoutLeft = nextViewInfo.add?.left().equal(to: prevViewInfo.view.frameView).right().enable
                } else {
                    nextViewInfo.layoutLeft = nextViewInfo.add?.left().enable
                }
            } else if let prevViewInfo {
                prevViewInfo.removeLayRight()
                prevViewInfo.layoutRight = prevViewInfo.add?.right().enable
            }

            return viewInfo.view
        }
    }
}

public extension OA.UI.Stack {
    enum Direction {
        case vertical, horizontal
    }
}

private extension OA.UI.Stack {
    class ViewInfo {
        public let view: OA.UI.View

        public var layoutTop: OA.Layout.Constraint?
        public var layoutBottom: OA.Layout.Constraint?
        public var layoutLeft: OA.Layout.Constraint?
        public var layoutRight: OA.Layout.Constraint?
        private weak var _parentStack: OA.UI.Stack? = nil

        @MainActor
        public var parentStack: OA.UI.Stack? {
            get { self._parentStack }
            set {
                if newValue == nil {
                    self.removeLayTop()
                    self.removeLayBottom()
                    self.removeLayLeft()
                    self.removeLayRight()
                    self.parentStack?.containerView.removeSubviews(views: [self.view.frameView])
                }

                self._parentStack = newValue
                self.view.parentStack = newValue

            }
        }

        init(view: OA.UI.View) {
            self.view = view
            self.layoutTop = nil
            self.layoutBottom = nil
            self.layoutLeft = nil
            self.layoutRight = nil
            print("🔴 OA.UI.ViewInfo \(OA.Helper.id(obj: self))")
        }
        
        deinit {
            print("🟢 OA.UI.ViewInfo \(OA.Helper.id(obj: self))")
        }

        @MainActor
        public var add: OA.Layout.Single? {
            guard let parentStack = self.parentStack else { return nil }
            return self.view.frameView.add(to: parentStack.containerView)
        }
        @MainActor
        public func removeLayBottom() {
            guard let layoutConstraint = self.layoutBottom else { return }
            NSLayoutConstraint.deactivate([layoutConstraint])
            self.parentStack?.containerView.removeConstraint(layoutConstraint)
            self.view.frameView.removeConstraint(layoutConstraint)
            self.layoutBottom = nil
        }
        @MainActor
        public func removeLayRight() {
            guard let layoutConstraint = self.layoutRight else { return }
            NSLayoutConstraint.deactivate([layoutConstraint])
            self.parentStack?.containerView.removeConstraint(layoutConstraint)
            self.view.frameView.removeConstraint(layoutConstraint)
            self.layoutRight = nil
        }
        @MainActor
        public func removeLayTop() {
            guard let layoutConstraint = self.layoutTop else { return }
            NSLayoutConstraint.deactivate([layoutConstraint])
            self.parentStack?.containerView.removeConstraint(layoutConstraint)
            self.view.frameView.removeConstraint(layoutConstraint)
            self.layoutTop = nil
        }
        @MainActor
        public func removeLayLeft() {
            guard let layoutConstraint = self.layoutLeft else { return }
            NSLayoutConstraint.deactivate([layoutConstraint])
            self.parentStack?.containerView.removeConstraint(layoutConstraint)
            self.view.frameView.removeConstraint(layoutConstraint)
            self.layoutLeft = nil
        }
    }
}
