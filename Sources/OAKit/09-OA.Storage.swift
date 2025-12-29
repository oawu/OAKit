//
//  09-OA.Storage.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/24.
//

import Foundation

public extension OA {
    public actor Storage {
        public static let Shared = Storage()
        
        private var _cache: [String: Any] = [:]
        private let _encoder = JSONEncoder()
        private let _decoder = JSONDecoder()
        
        private init() {}
        private func _key<T>(for type: T.Type, isArray: Bool) -> String {
            let prefix = isArray ? "Array" : "Single"
            return "OA.Storage.\(prefix).\(String(describing: type))"
        }
        
        @discardableResult
        public func set<T: Codable>(models: [T]) -> Bool {
            let key = self._key(for: T.self, isArray: true)
            
            self._cache[key] = models
            
            if models.isEmpty {
                UserDefaults.standard.removeObject(forKey: key)
                return true
            }

            do {
                let data = try self._encoder.encode(models)
                UserDefaults.standard.set(data, forKey: key)
                return true
            } catch {
                return false
            }
        }
        
        public func get<T: Codable>(model type: T.Type) -> [T] {
            let key = self._key(for: T.self, isArray: true)
            
            if let cachedData = self._cache[key] as? [T] {
                return cachedData
            }

            guard let data = UserDefaults.standard.data(forKey: key) else {
                return []
            }
            
            let models: [T] = (try? self._decoder.decode([T].self, from: data)) ?? []
            self._cache[key] = models
            return models
        }
        
        @discardableResult
        public func push<T: Codable>(model: T) -> Bool {
            var models = self.get(model: T.self)
            models.append(model)
            return self.set(models: models)
        }
        
        @discardableResult
        public func shift<T: Codable>(model type: T.Type) -> T? {
            var models = self.get(model: type)
            guard !models.isEmpty else { return nil }
            let model = models.remove(at: 0)
            self.set(models: models)
            return model
        }
        
        @discardableResult
        public func pop<T: Codable>(model type: T.Type) -> T? {
            var models: [T] = self.get(model: type)
            let model = models.popLast()
            self.set(models: models)
            return model
        }
        @discardableResult
        public func unshift<T: Codable>(model: T) -> Bool {
            var models: [T] = self.get(model: T.self)
            models.insert(model, at: 0)
            return self.set(models: models)
        }
        
        @discardableResult public func truncate<T: Codable>(model type: T.Type) -> Bool {
            self._cache.removeValue(forKey: self._key(for: T.self, isArray: true))
            return self.set(models: [T]())
        }
        
        @discardableResult public func all<T: Codable>(model type: T.Type) -> [T] { self.get(model: type) }

        @discardableResult public func count<T: Codable>(model type: T.Type) -> Int { self.get(model: type).count }

        @discardableResult public func first<T: Codable>(model type: T.Type) -> T? { self.all(model: type).first }

        @discardableResult public func last<T: Codable>(model type: T.Type) -> T? { self.all(model: type).last }
        
        @discardableResult public func save<T: Codable>(_ model: T?, ttl: TimeInterval? = nil) -> Bool {
            let key =  self._key(for: T.self, isArray: false)
            
            guard let model = model else {
                self._cache.removeValue(forKey: key)
                UserDefaults.standard.removeObject(forKey: key)
                return true
            }
            
            let expireDate = ttl.map { Date().addingTimeInterval($0) }
            let wrapper = OA.Storage._TTLWrapper(data: model, expireDate: expireDate)
            
            self._cache[key] = wrapper
            
            if let data = try? self._encoder.encode(wrapper) {
                UserDefaults.standard.set(data, forKey: key)
                return true
            }
            return false
        }
        
        public func fetch<T: Codable>(_ type: T.Type) -> T? {
            let key =  self._key(for: T.self, isArray: false)

            if let wrapper = self._cache[key] as? OA.Storage._TTLWrapper<T> {
                if !wrapper.isExpired {
                    return wrapper.data
                }
                self._cache.removeValue(forKey: key)
                UserDefaults.standard.removeObject(forKey: key)
                return nil
            }
            
            guard let data = UserDefaults.standard.data(forKey: key),
                  let wrapper = try? self._decoder.decode(OA.Storage._TTLWrapper<T>.self, from: data) else {
                return nil
            }

            if wrapper.isExpired {
                UserDefaults.standard.removeObject(forKey: key)
                return nil
            }
            
            self._cache[key] = wrapper
            return wrapper.data
        }
        
        public func setRaw(data: Data, key: String) -> Bool {
            UserDefaults.standard.set(data, forKey: "OA.Storage.Data.\(key)")
            return true
        }

        public func getRaw(key: String) -> Data? {
            return UserDefaults.standard.data(forKey: "OA.Storage.Data.\(key)")
        }
    }
}


fileprivate extension OA.Storage {
    fileprivate struct _TTLWrapper<T: Codable>: Codable {
        let data: T
        let expireDate: Date? // nil 表示永不過期
        
        var isExpired: Bool {
            guard let expireDate = expireDate else { return false }
            return Date() > expireDate
        }
    }
}
