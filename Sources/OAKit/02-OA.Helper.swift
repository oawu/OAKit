//
//  File.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/23.
//

import Foundation

public extension OA.Helper {
    static func randomString(count: Int = 32, allowed: String = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ") -> String {
        let chars = Array(allowed)
        let max = chars.count
        
        var output: String = ""

        for _ in 0 ..< count {
            let r = Int.random(in: 0..<max)
            output.append(chars[r])
        }

        return output
    }
    static func id(obj: AnyObject) -> UInt { .init(bitPattern: ObjectIdentifier(obj)) }
    static func id(obj: Any.Type) -> UInt { .init(bitPattern: ObjectIdentifier(obj)) }
    
    static func id(obj: AnyObject) -> String {
        let id: UInt = Self.id(obj: obj)
        return .init(format: "0x%016llx", id)
    }
    static func id(obj: Any.Type) -> String {
        let id: UInt = Self.id(obj: obj)
        return .init(format: "0x%016llx", id)
    }
    
    internal struct AnyEncodable: Encodable {
        private let _encode: (Encoder) throws -> Void
        
        init(_ value: Encodable) {
            self._encode = { try value.encode(to: $0) }
        }
        public func encode(to encoder: Encoder) throws {
            try self._encode(encoder)
        }
    }
    
    static func timeago(unixtime: UInt64) -> String {
        let now: UInt64 = UInt64(Date().timeIntervalSince1970) // 直接從 Date 拿更標準
        let diff: UInt64 = now > unixtime ? now - unixtime : 0
        let conditions: [(base: UInt64, format: String)] = [
            (10, "現在"),
            (6,  "不到 1 分鐘"),
            (60, "%d 分鐘前"),
            (24, "%d 小時前"),
            (30, "%d 天前"),
            (12, "%d 個月前")
        ]
        var unit: UInt64 = 1

        for condition in conditions {
            let nextThreshold = condition.base * unit
            
            if diff < nextThreshold {
                return String(format: condition.format, diff / unit)
            }
            unit = nextThreshold
        }
        return .init(format: "%d 年前", diff / unit)
    }
}

