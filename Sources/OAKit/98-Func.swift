//
//  98-Func.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/23.
//

import UIKit

@discardableResult public func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat) -> UIColor {
    let multiplier: CGFloat = 1.0 / 255.0
    return .init(red: r * multiplier, green: g * multiplier, blue: b * multiplier, alpha: a)
}

@discardableResult public func hex(_ hex: Int, alpha: CGFloat = 1.0) -> UIColor {
    return rgba(CGFloat((hex >> 16) & 0xFF), CGFloat((hex >> 8) & 0xFF), CGFloat(hex & 0xFF), alpha)
}
