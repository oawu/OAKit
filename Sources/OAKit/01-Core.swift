// The Swift Programming Language
// https://docs.swift.org/swift-book

import UIKit

public enum OA {
    public enum Helper {}
    public enum Http {}
    public enum View {}
    public enum UI {}
    public enum Timer {}
    public enum HUD {}
}

public extension OA {
    protocol TableCell: UITableViewCell {
        static var id: String { get }
    }
}
public extension OA.TableCell {
    static var id: String { .init(reflecting: self) }
}
