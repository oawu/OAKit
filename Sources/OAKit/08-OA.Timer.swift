//
//  08-OA.Timer.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/24.
//

import Foundation

@MainActor
public extension OA.Timer {
    private static var _all: [String: Foundation.Timer] = [:]

    @discardableResult static func has(key: String) -> Bool { self._all[key] != nil }

    @discardableResult static func clean(key: String) -> Bool {
        if let tmp = self._all[key] {
            tmp.invalidate()
        }

        self._all.removeValue(forKey: key)

        return self._all[key] == nil
    }

    @discardableResult static func cleanAll() -> Bool {
        self._all.forEach { key, _ in self.clean(key: key) }
        return true
    }

    @discardableResult static func delay(
        key: String,
        second: TimeInterval,
        replace: Bool = true,
        repeats: Bool = false,
        closure: @escaping @MainActor () -> ()) -> Foundation.Timer {

        if let timer = Self._all[key], replace {
            guard Self.clean(key: key) else {
                return timer
            }
        }

        let timer: Foundation.Timer = Foundation.Timer.scheduledTimer(withTimeInterval: second, repeats: repeats) { _ in
            Task { @MainActor in
                if !repeats { Self.clean(key: key) }
                closure()
            }
        }

        Self._all[key] = timer

        return timer
    }

    @discardableResult static func loop(
        key: String,
        second: TimeInterval,
        replace: Bool = true,
        delay: Bool = false,
        block: @escaping @MainActor () -> ()) -> Foundation.Timer {

        if let timer = Self._all[key], replace {
            timer.invalidate()
            guard Self.clean(key: key) else {
                return timer
            }
        }

        if !delay {
            block()
        }

        let timer: Foundation.Timer = Foundation.Timer.scheduledTimer(withTimeInterval: second, repeats: true) { _ in
            Task { @MainActor in
                block()
            }
        }
        Self._all[key] = timer
        return timer
    }
}

@MainActor @discardableResult public func setTimeout(second: TimeInterval, key: String = "", closure: @escaping @MainActor () -> (), replace: Bool = false) -> Foundation.Timer {
    OA.Timer.delay(key: key, second: second, replace: replace, repeats: false, closure: closure)
}
@MainActor @discardableResult public func setTimeout(second: TimeInterval, closure: @escaping @MainActor () -> (), replace: Bool = false) -> Foundation.Timer {
    setTimeout(second: second, key: OA.Helper.randomString(), closure: closure, replace: replace)
}
@MainActor @discardableResult public func setInterval(second: TimeInterval, key: String = "", closure: @escaping @MainActor () -> (), replace: Bool = false) -> Foundation.Timer {
    OA.Timer.delay(key: key, second: second, replace: replace, repeats: true, closure: closure)
}
@MainActor @discardableResult public func setInterval(second: TimeInterval, closure: @escaping @MainActor () -> (), replace: Bool = false) -> Foundation.Timer {
    setTimeout(second: second, key: "", closure: closure, replace: replace)
}
