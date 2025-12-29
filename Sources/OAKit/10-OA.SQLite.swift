//
//  10-OA.SQLite.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/24.
//

import Foundation
import SQLite3

fileprivate final class _SQLite_Box: @unchecked Sendable {
    public var db: OpaquePointer?
    fileprivate init(_ db: OpaquePointer?) { self.db = db }
    
    deinit {
        if let db = self.db {
            sqlite3_close(db)
            print("SQLite 連線已安全關閉")
        }
    }
}
fileprivate actor _SQLite_Database {
    private let _dbBox: _SQLite_Box
    
    fileprivate init(path: String, readOnly: Bool) throws {
        var db: OpaquePointer?

        guard sqlite3_open_v2(path, &db, readOnly ? SQLITE_OPEN_READONLY : (SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE), nil) == SQLITE_OK else {
            throw OA.SQLite.Error(message: "無法開啟資料庫")
        }
        

        self._dbBox = _SQLite_Box(db)
        
        if readOnly {
            return
        }
        
        let sql: String = "PRAGMA journal_mode=WAL;"
        if sqlite3_exec(db, sql, nil, nil, nil) != SQLITE_OK {
            throw OA.SQLite.Error(message: "執行指令失敗: \(sql)")
        }
    }
    fileprivate func execute<T>(cmd: OA.SQLite.Cmd) throws -> T {
        guard let db = self._dbBox.db else { throw OA.SQLite.Error(message: "資料庫指標無效") }
        
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, cmd.sql, -1, &statement, nil) != SQLITE_OK {
            throw OA.SQLite.Error(message: "SQL 準備失敗: \(cmd.sql)")
        }
        
        defer {
            sqlite3_finalize(statement)
        }

        // 1. 綁定數值
        for (i, value) in cmd.values.enumerated() {
            let j = Int32(i + 1)
            switch value {
            case .str(let s): sqlite3_bind_text(statement, j, (s as NSString).utf8String, -1, nil)
            case .int(let v): sqlite3_bind_int64(statement, j, v)
            case .uint(let v): sqlite3_bind_int64(statement, j, Int64(bitPattern: v))
            case .double(let v): sqlite3_bind_double(statement, j, v)
            case .null: sqlite3_bind_null(statement, j)
            }
        }

        // 2. 執行與結果轉換
        if T.self == OA.SQLite.Dictionaries.self || T.self == OA.SQLite.Dictionaries?.self {
            return _fetch(statement: statement!) as! T
        } else if T.self == UInt64.self || T.self == UInt64?.self {
            if sqlite3_step(statement) == SQLITE_DONE {
                return UInt64(sqlite3_last_insert_rowid(db)) as! T
            } else {
                return 0 as! T
            }
        } else if T.self == Bool.self || T.self == Bool?.self {
            return (sqlite3_step(statement) == SQLITE_DONE) as! T
        }

        throw OA.SQLite.Error(message: "SQL 執行失敗或結果類型不符")
    }
    private func _fetch(statement: OpaquePointer) -> OA.SQLite.Dictionaries {
        var rows: OA.SQLite.Dictionaries = []
        
        while sqlite3_step(statement) == SQLITE_ROW {
            var row: OA.SQLite.Dictionary = [:]
            let count = sqlite3_column_count(statement)
            for i in 0..<count {
                let name = String(cString: sqlite3_column_name(statement, i))
                switch sqlite3_column_type(statement, i) {
                case SQLITE_INTEGER: row[name] = sqlite3_column_int64(statement, i)
                case SQLITE_FLOAT:   row[name] = sqlite3_column_double(statement, i)
                case SQLITE_TEXT:    row[name] = String(cString: sqlite3_column_text(statement, i))
                case SQLITE_NULL:    row[name] = nil
                default:             row[name] = nil
                }
            }
            rows.append(row)
        }
        return rows
    }
}

extension OA {
    public actor SQLite {
        public static let Shared = OA.SQLite()
        
        private var _wDatabase: _SQLite_Database?
        private var _rDatabases: [_SQLite_Database] = []
        private var _rDatabaseIndex = 0
        private let _rDatabaseMax = 3
        
        fileprivate init() {}

        public func execute<T: Sendable>(cmd: OA.SQLite.Cmd, isRead: Bool? = nil, dbName: String = "OA") async throws -> T {
            let isRead = isRead ?? cmd.sql.trimmingCharacters(in: .whitespacesAndNewlines).uppercased().hasPrefix("SELECT")
            let executor = try self._getExecutor(isRead: isRead, dbName: dbName)
            return try await executor.execute(cmd: .init(sql: cmd.sql, values: cmd.values))
        }

        private func _getExecutor(isRead: Bool, dbName: String) throws -> _SQLite_Database {
            guard let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                throw OA.SQLite.Error(message: "找不到 Document 目錄")
            }
            
            let path: String = url.appendingPathComponent("\(dbName).db").path
            
            if isRead { // Reader
                if self._rDatabases.count < self._rDatabaseMax {
                    let rDatabase = try _SQLite_Database(path: path, readOnly: true)
                    self._rDatabases.append(rDatabase)
                    return rDatabase
                }
                let rDatabase = self._rDatabases[self._rDatabaseIndex]
                self._rDatabaseIndex = (self._rDatabaseIndex + 1) % self._rDatabaseMax
                return rDatabase
            }
            
            // Writer
            if let wDatabase = self._wDatabase { return wDatabase }
            let wDatabase = try _SQLite_Database(path: path, readOnly: false)
            self._wDatabase = wDatabase
            return wDatabase
        }
    }
}

extension OA.SQLite {
    public typealias Dictionary = [String: Sendable]
    public typealias Dictionaries = [Dictionary]
    
    public struct Error: Swift.Error, Sendable {
        public let message: String
    }

    public struct Cmd: Decodable, Sendable {
        let sql: String
        let values: [Value]

        public init(sql: String, values: [Value]) {
            self.sql = sql
            self.values = values
        }
        public enum Value: Decodable, Sendable {
            case null
            case str(String)
            case int(Int64)
            case uint(UInt64)
            case double(Double)
            
            enum CodingKeys: String, CodingKey {
                case type, val
            }
            
            public init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                
                let type = try? container.decode(String.self, forKey: .type)
                switch type {
                case "str":
                    if let value = try? container.decode(String.self, forKey: .val) {
                        self = .str(value)
                    } else {
                        throw DecodingError.dataCorrupted(.init(codingPath: [CodingKeys.val], debugDescription: "格式錯誤，應該要為字串"))
                    }
                    
                case "int":
                    if let value: UInt64 = try? container.decode(UInt64.self, forKey: .val) {
                        self = .uint(.init(value))
                    } else if let value: UInt32 = try? container.decode(UInt32.self, forKey: .val) {
                        self = .uint(.init(value))
                    } else if let value: UInt16 = try? container.decode(UInt16.self, forKey: .val) {
                        self = .uint(.init(value))
                    } else if let value: UInt8 = try? container.decode(UInt8.self, forKey: .val) {
                        self = .uint(.init(value))
                    } else if let value: UInt = try? container.decode(UInt.self, forKey: .val) {
                        self = .uint(.init(value))
                    } else if let value: Int64 = try? container.decode(Int64.self, forKey: .val) {
                        self = .int(.init(value))
                    } else if let value: Int32 = try? container.decode(Int32.self, forKey: .val) {
                        self = .int(.init(value))
                    } else if let value: Int16 = try? container.decode(Int16.self, forKey: .val) {
                        self = .int(.init(value))
                    } else if let value: Int8 = try? container.decode(Int8.self, forKey: .val) {
                        self = .int(.init(value))
                    } else if let value: Int = try? container.decode(Int.self, forKey: .val) {
                        self = .int(.init(value))
                    } else {
                        throw DecodingError.dataCorrupted(.init(codingPath: [CodingKeys.val], debugDescription: "格式錯誤，應該要為整數"))
                    }
                    
                case "double":
                    if #available(iOS 14.0, *) {
                        if let value: Double = try? container.decode(Double.self, forKey: .val) {
                            self = .double(value)
                        } else if let value: Float = try? container.decode(Float.self, forKey: .val) {
                            self = .double(.init(value))
                        } else if let value: Float64 = try? container.decode(Float64.self, forKey: .val) {
                            self = .double(.init(value))
                        } else if let value: Float32 = try? container.decode(Float32.self, forKey: .val) {
                            self = .double(.init(value))
                        } else if let value: Float16 = try? container.decode(Float16.self, forKey: .val) {
                            self = .double(.init(value))
                        } else if let value: CGFloat = try? container.decode(CGFloat.self, forKey: .val) {
                            self = .double(.init(value))
                        } else {
                            throw DecodingError.dataCorrupted(.init(codingPath: [CodingKeys.val], debugDescription: "格式錯誤，應該要為浮點數"))
                        }
                    } else {
                        if let value: Double = try? container.decode(Double.self, forKey: .val) {
                            self = .double(value)
                        } else if let value: Float = try? container.decode(Float.self, forKey: .val) {
                            self = .double(.init(value))
                        } else if let value: Float64 = try? container.decode(Float64.self, forKey: .val) {
                            self = .double(.init(value))
                        } else if let value: Float32 = try? container.decode(Float32.self, forKey: .val) {
                            self = .double(.init(value))
                        } else if let value: CGFloat = try? container.decode(CGFloat.self, forKey: .val) {
                            self = .double(.init(value))
                        } else {
                            throw DecodingError.dataCorrupted(.init(codingPath: [CodingKeys.val], debugDescription: "格式錯誤，應該要為浮點數"))
                        }
                    }
                    
                case "null":
                    self = .null
                
                default:
                    throw DecodingError.dataCorrupted(.init(codingPath: [CodingKeys.type], debugDescription: "格式錯誤"))
                    
                }
            }
            
            public init(type: String, value: Any) {
                switch type {
                case "int":
                    switch value {
                    case let value as UInt64: self = .uint(.init(value))
                    case let value as UInt32: self = .uint(.init(value))
                    case let value as UInt16: self = .uint(.init(value))
                    case let value as UInt8: self = .uint(.init(value))
                    case let value as UInt: self = .uint(.init(value))

                    case let value as Int64: self = .int(.init(value))
                    case let value as Int32: self = .int(.init(value))
                    case let value as Int16: self = .int(.init(value))
                    case let value as Int8: self = .int(.init(value))
                    case let value as Int: self = .int(.init(value))

                    default: self = .null
                    }

                case "double":
                    if #available(iOS 14.0, *) {
                        switch value {
                        case let value as Double: self = .double(value)

                        case let value as Float: self = .double(.init(value))
                        case let value as Float64: self = .double(.init(value))
                        case let value as Float32: self = .double(.init(value))
                        case let value as Float16: self = .double(.init(value))
                        case let value as CGFloat: self = .double(.init(value))
                        default: self = .null
                        }
                    } else {
                        switch value {
                        case let value as Double: self = .double(value)

                        case let value as Float: self = .double(.init(value))
                        case let value as Float64: self = .double(.init(value))
                        case let value as Float32: self = .double(.init(value))
                        case let value as CGFloat: self = .double(.init(value))
                        default: self = .null
                        }
                    }

                case "str":
                    switch value {
                    case let value as String: self = .str(value)
                    default: self = .null
                    }

                default:
                    self = .null
                }
            }
        }
    }
}
