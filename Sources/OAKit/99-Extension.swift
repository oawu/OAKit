//
//  99-Extension.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/23.
//

import UIKit
import SafariServices

public extension UIView {
    @MainActor
    @discardableResult public func add(to parentView: UIView, _ closure: (OA.Layout) -> ()) -> Self {
        var constraints: [OA.Layout.Constraint] = []
        return self.add(to: parentView, constraints: &constraints, closure)
    }

    @MainActor
    @discardableResult public func add(to parentView: UIView, constraints: inout [OA.Layout.Constraint], _ closure: (OA.Layout) -> ()) -> Self {
        let constraintMaker: OA.Layout = .init(childView: self)
        closure(constraintMaker)
        constraints = constraintMaker._exec(parentView: parentView)
        return self
    }

    @MainActor
    @discardableResult public func add(to parentView: UIView) -> OA.Layout.Single { .init(childView: self, parentView: parentView) }

    @MainActor
    @discardableResult public func remove() -> Self {
        self.subviews.forEach { $0.remove() }

        NSLayoutConstraint.deactivate(self.constraints)

        if let parentView: UIView = self.superview {
            parentView.removeConstraints(parentView.constraints.filter { $0.firstItem === self || $0.secondItem === self })
        }

        self.removeFromSuperview()
        return self
    }

    @MainActor
    @discardableResult public func removeSubviews(views: [UIView]? = nil) -> Self {
        let subviews: [UIView]
        if let views {
            subviews = self.subviews.filter { views.contains($0) }
        } else {
            subviews = self.subviews
        }
        for subview in subviews {
            _ = subview.remove()
        }
        return self
    }

    @MainActor
    @discardableResult public func border(width: CGFloat, color: UIColor) -> Self {
        self.layer.borderWidth = width / UIScreen.main.scale
        self.layer.borderColor = color.cgColor
        return self
    }

    @MainActor
    @discardableResult public func shadow(x: CGFloat, y: CGFloat, radius: CGFloat, color: UIColor, opacity: CGFloat? = nil) -> Self {
        self.layer.shadowOffset  = .init(width: x, height: y)
        self.layer.shadowRadius  = radius / UIScreen.main.scale
        self.layer.shadowColor   = color.cgColor
        self.layer.shadowOpacity = .init(opacity ?? 1)
        return self
    }

    @MainActor
    @discardableResult public func blur(style: UIBlurEffect.Style, radius: CGFloat? = nil) -> UIVisualEffectView {
        let blur = UIVisualEffectView()
        blur.effect = UIBlurEffect(style: style)
        blur.clipsToBounds = true
        blur.layer.cornerRadius = radius ?? self.layer.cornerRadius
        blur.layer.maskedCorners = self.layer.maskedCorners
        blur.add(to: self) { $0.fit() }
        return blur
    }
}

public extension UIFont {
    public func withTraits(traits: UIFontDescriptor.SymbolicTraits) -> UIFont {
        if let descriptor = fontDescriptor.withSymbolicTraits(traits) {
            return UIFont(descriptor: descriptor, size: 0)
        }
        return self // 若失敗回傳原字體，避免強制解包崩潰
    }
    public func bold() -> UIFont { self.withTraits(traits: .traitBold) }
    public func italic() -> UIFont { self.withTraits(traits: .traitItalic) }
}

public extension UITextField {
    public var textFont: UIFont? {
        set {
            self.font = newValue
            self.adjustsFontForContentSizeCategory = true
        }
        get {
            self.font
        }
    }
}
public extension UITextView {
    public var textFont: UIFont? {
        set {
            self.font = newValue
            self.adjustsFontForContentSizeCategory = true
        }
        get {
            self.font
        }
    }
}
public extension UILabel {
    public var textFont: UIFont? {
        set {
            self.font = newValue
            self.adjustsFontForContentSizeCategory = true
        }
        get {
            self.font
        }
    }
}

public extension UITableView {
    @discardableResult public func register<T: OA.TableCell>(cell: T.Type) -> Self {
        self.register(cell, forCellReuseIdentifier: cell.id)
        return self
    }

    @discardableResult public func reusable<T: OA.TableCell>(cell: T.Type, indexPath: IndexPath) -> T {
        if let cell = self.dequeueReusableCell(withIdentifier: cell.id, for: indexPath) as? T {
            cell
        } else {
            .init()
        }
    }
}

public extension UINavigationController {
    public func pushViewController(_ viewController: UIViewController, animated: Bool, completion: (() -> ())?) {
        self.pushViewController(viewController, animated: animated)

        guard let completion else { return }

        guard animated, let coordinator = transitionCoordinator else {
            return DispatchQueue.main.async { completion() }
        }

        coordinator.animate(alongsideTransition: nil) { _ in completion() }
    }

    public func popViewController(animated: Bool, completion: (() -> ())?) {
        self.popViewController(animated: animated)

        guard let completion else { return }

        guard animated, let coordinator = transitionCoordinator else {
            return completion()
        }
        coordinator.animate(alongsideTransition: nil) { _ in completion() }
    }
}
public extension UIAlertController {
    public func presentTo(_ vc: UIViewController?, animated: Bool = true, completion: (() -> ())? = nil) {
        guard let vc, !vc.isKind(of: UIAlertController.self) else { return }
        vc.present(self, animated: animated, completion: completion)
    }
    @discardableResult public func addAction(_ action: UIAlertAction, isPreferred: Bool = false) -> Self {
        self.addAction(action)
        if isPreferred {
            self.preferredAction = action
        }
        return self
    }
    @discardableResult public func addTextField(placeholder: String, configurationHandler: ((UITextField) -> Void)? = nil) -> Self {
        self.addTextField { input in
            input.placeholder = placeholder
            configurationHandler?(input)
        }
        return self
    }
}

public extension SFSafariViewController {
    public func presentTo(_ vc: UIViewController?, animated: Bool = true, completion: (() -> ())? = nil) {
        guard let vc, !vc.isKind(of: UIAlertController.self) else { return }
        vc.present(self, animated: animated, completion: completion)
    }
}

public extension UIImage {
    public func thumbnail(maxSize: Int, minSize: Int, times: Int = 5) -> Data? {
        var maxQuality: CGFloat = 1.0
        var minQuality: CGFloat = 0.0
        var bestData: Data? = nil

        for _ in 1...times {
            let thisQuality: CGFloat = (maxQuality + minQuality) / 2
            guard let data: Data = self.jpegData(compressionQuality: thisQuality) else {
                return bestData
            }

            bestData = data

            let thisSize = data.count
            if thisSize > maxSize {
                maxQuality = thisQuality
            } else {
                minQuality = thisQuality
                if thisSize > minSize {
                    return bestData
                }
            }
        }

        return bestData
    }
}

public extension TimeInterval {
    public var datetime: String {
        let format: DateFormatter = .init()
        format.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return format.string(from: .init(timeIntervalSince1970: self))
    }
    public static var today: TimeInterval {
        let format: DateFormatter = .init()
        format.dateFormat = "yyyy-MM-dd 00:00:00"
        format.timeZone = .current
        return format.date(from: format.string(from: .init(timeIntervalSince1970: .now)))?.timeIntervalSince1970 ?? .now
    }
    public static var now: TimeInterval { NSDate().timeIntervalSince1970 }
}

public extension Date {
    func format(format str: String) -> String {
        let format: DateFormatter = .init()
        format.dateFormat = str
        return format.string(from: self)
    }
}

public extension BinaryInteger {
    public func format(style: NumberFormatter.Style = .decimal) -> String {
        let format = NumberFormatter()
        format.numberStyle = style
        return format.string(from: NSNumber(value: Int64(self))) ?? "\(self)"
    }
}
