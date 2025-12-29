//
//  File.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/23.
//

import Foundation

fileprivate let _allowedCharacterSet: CharacterSet = {
    var tmp: CharacterSet = .urlQueryAllowed
    tmp.remove(charactersIn: ";/?:@&=+$, ")
    return tmp
}()
fileprivate func _toString(data: Data?) -> String? {
    if let data {
        return .init(decoding: data, as: UTF8.self)
    } else {
        return nil
    }
}
fileprivate func _httpBody(request: inout URLRequest, payload: OA.Http.Request.Payload?) -> Data {
    guard let payload else { return .init() }
    
    switch payload {
    case .formEncoded(let rows):
        guard let rows else { return .init() }
        
        var _rows: [String] = []
        var _logs: [String] = []
        for (key, value) in rows {
            if let key,
               let encodeKey = key.addingPercentEncoding(withAllowedCharacters: _allowedCharacterSet),
               let value,
               let encodeValue = value.addingPercentEncoding(withAllowedCharacters: _allowedCharacterSet) {
                _rows.append("\(encodeKey)=\(encodeValue)")
                _logs.append("\(key)=\(value)")
            }
        }
        
        if let data: Data = _rows.joined(separator: "&").data(using: .utf8) {
            request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
            return data
        }
        
        return .init()

    case .formData(let rows):
        guard let rows else { return .init() }
        
        let boundary = "--\(OA.Helper.randomString())"
        
        var data: Data = .init()
        var _logs: [String] = []

        for (key, value) in rows {
            if let key, let value {
                switch value {
                case .text(let text):
                    if let text {
                        if let row: Data = "--\(boundary)\r\nContent-Disposition: form-data; name=\"\(key)\"\r\nContent-Type: text/plain; charset=UTF-8\r\n\r\n\(text)\r\n".data(using: .utf8) {
                            _logs.append("--\(boundary)\nContent-Disposition: form-data; name=\"\(key)\"\nContent-Type: text/plain; charset=UTF-8\n\n\(text)\n")
                            data.append(row)
                        }
                    }

                case .file(let file):
                    if let file, let _data: Data = file.data {
                        if let header: Data = "--\(boundary)\r\nContent-Disposition: form-data; name=\"\(key)\"; filename=\"\(file.name ?? OA.Helper.randomString(count: 10))\"\r\nContent-Type: \(file.mime)\r\n\r\n".data(using: .utf8),
                           let footer: Data = "\r\n".data(using: .utf8) {
                            _logs.append("--\(boundary)\nContent-Disposition: form-data; name=\"\(key)\"; filename=\"\(file.name ?? OA.Helper.randomString(count: 10))\"\nContent-Type: \(file.mime)\n\n(data)\n")
                            data.append(header)
                            data.append(_data)
                            data.append(footer)
                        }
                    }
                }
            }
        }
        
        if data.isEmpty { return .init() }
        
        guard let end: Data = "--\(boundary)--\r\n".data(using: .utf8) else { return .init() }
        
        _logs.append("--\(boundary)--\n")
        
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        data.append(end)
        return data
        
    case .raw(let raw):
        guard let raw else { return .init() }

        switch raw {
        case .text(let text):
            if let text, let data = text.data(using: .utf8) {
                request.setValue("text/plain; charset=utf-8", forHTTPHeaderField: "Content-Type")
                return data
            } else {
                return .init()
            }

        case .model(let model):
            if let model, let data = try? JSONEncoder().encode(model) {
                request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
                return data
            } else {
                return .init()
            }

        case .models(let models):
            if let wrapper: [OA.Helper.AnyEncodable] = models?.compactMap({ $0 }).map { OA.Helper.AnyEncodable($0) },
            let data = try? JSONEncoder().encode(wrapper) {
                request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
                return data
            } else {
                return .init()
            }
        }
    }
}
fileprivate func _send(
    method: OA.Http.Request.Method? = nil,
    url: URL? = nil,
    header: [String?: String?]? = nil,
    query: [String?: String?]? = nil,
    payload: OA.Http.Request.Payload? = nil,
    cache: Bool? = nil,
    queue: OperationQueue? = nil,
    delegate: URLSessionDelegate? = nil,
    result: OA.Http.ClosureResponseResult? = nil
) {
    guard let url else {
        return result?(.failure(.nil(.url))) ?? ()
    }
    guard let method else {
        return result?(.failure(.nil(.method))) ?? ()
    }

    guard var urlComponents: URLComponents = .init(url: url, resolvingAgainstBaseURL: true) else {
        return result?(.failure(.urlComponents(url))) ?? ()
    }

    let queries: [URLQueryItem] = (query ?? [:]).compactMap {
        if let key = $0.key, let value = $0.value, let value = value.addingPercentEncoding(withAllowedCharacters: _allowedCharacterSet) {
            return .init(name: key, value: value)
        } else {
            return nil
        }
    }

    if !queries.isEmpty {
        urlComponents.queryItems = queries
    }

    guard let url = urlComponents.url else {
        return result?(.failure(.urlComponents(url))) ?? ()
    }
    
    var request: URLRequest = .init(url: url)
    request.httpMethod = method.rawValue.uppercased()
    for (key, value) in (header ?? [:]) {
        if let key, let value {
            request.setValue(value, forHTTPHeaderField: key)
        }
    }

    if !method.isWithoutPayload {
        request.httpBody = _httpBody(request: &request, payload: payload)
    }
    
    
    let config: URLSessionConfiguration = .default

    if !(cache ?? false) {
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
    }

    let session: URLSession = .init(configuration: config, delegate: delegate, delegateQueue: queue)

    session.dataTask(with: request) { [weak session] data, _response, error in
        defer {
            session?.finishTasksAndInvalidate()
        }

        if let error {
            return result?(.failure(.exec(error))) ?? ()
        }

        guard let data else {
            return result?(.failure(.nil(.data))) ?? ()
        }

        guard let _response, let httpUrlResponse = _response as? HTTPURLResponse else {
            return result?(.failure(.nil(.response))) ?? ()
        }
        
        var header: [String: String] = [:]
        for (key, value) in httpUrlResponse.allHeaderFields {
            if let key = key as? String, let value = value as? String {
                header[key] = value
            }
        }
        
        let response: OA.Http.Response = .init(
            code: .init(truncatingIfNeeded: httpUrlResponse.statusCode),
            header: header,
            payload: .init(data: data),
            mimeType: _response.mimeType,
            textEncodingName: _response.textEncodingName,
            suggestedFilename: _response.suggestedFilename,
            expectedContentLength: _response.expectedContentLength
        )
        
        guard response.code >= 200 && response.code < 300 else {
            return result?(.failure(.not200(response))) ?? ()
        }

        result?(.success(response))
    }.resume()
}

public extension OA.Http {
    public class Request: NSObject {
        private lazy var _url: URL? = nil
        private lazy var _method: OA.Http.Request.Method? = nil
        private lazy var _header: [String?: String?] = [:]
        private lazy var _query: [String?: String?] = [:]
        private lazy var _payload: OA.Http.Request.Payload? = nil
        private lazy var _progress: ClosureProgress? = nil

        private lazy var _workQueue: OperationQueue? = nil
        private lazy var _cache: Bool? = nil

        deinit {
            print("deinit \(self.description)")
        }

        public override init() {
            super.init()
        }
    }
}

public extension OA.Http.Request {
    @discardableResult public func url(_ url: URL?) -> Self {
        self._url = url
        return self
    }
    @discardableResult public func url(_ str: String?) -> Self {
        guard let str else {
            self._url = nil
            return self
        }
        self._url = .init(string: str)
        return self
    }
    @discardableResult public func method(_ method: OA.Http.Request.Method?) -> Self {
        self._method = method
        return self
    }
    @discardableResult public func queue(work queue: OperationQueue?) -> Self {
        self._workQueue = queue
        return self
    }
    @discardableResult public func cache(_ cache: Bool?) -> Self {
        self._cache = cache
        return self
    }
    @discardableResult public func header(key: String?, value: String?) -> Self {
        self._header[key] = value
        return self
    }
    @discardableResult public func query(key: String?, value: String?) -> Self {
        self._query[key] = value
        return self
    }
    @discardableResult public func payload(_ payload: OA.Http.Request.Payload?) -> Self {
        self._payload = payload
        return self
    }
    
    @discardableResult func progress(_ progress: OA.Http.ClosureProgress?) -> Self {
        self._progress = progress
        return self
    }
    
    public func send(done: OA.Http.ClosureResponseResult? = nil) {
        _send(
            method: self._method,
            url: self._url,
            header: self._header,
            query: self._query,
            payload: self._payload,
            cache: self._cache,
            queue: self._workQueue,
            delegate: self._progress != nil ? OA.Http._ProgressDelegate(progress: self._progress!) : nil,
            result: done
        )
    }
    public func send() async -> OA.Http.Response.Result {
        await withCheckedContinuation { [weak self] continuation in
            self?.send { continuation.resume(returning: $0) }
        }
    }
    public func send() async throws -> OA.Http.Response {
        try await withCheckedThrowingContinuation { [weak self] continuation in
            self?.send { result in
                switch result {
                case .failure(let error): continuation.resume(throwing: error)
                case .success(let response): continuation.resume(returning: response)
                }
            }
        }
    }
    
    public func send<M: Decodable & Sendable>(done: OA.Http.ClosureResponseResultModelResp<M>? = nil) {
        let isHeadMethod = self._method == .head
        _send(
            method: self._method,
            url: self._url,
            header: self._header,
            query: self._query,
            payload: self._payload,
            cache: self._cache,
            queue: self._workQueue,
            delegate: self._progress != nil ? OA.Http._ProgressDelegate(progress: self._progress!) : nil
        ) { result in
            switch result {
            case .failure(let err):
                return done?(.failure(err)) ?? ()
                
            case .success(let response):
                if isHeadMethod {
                    return done?(.failure(.methodHead(response))) ?? ()
                }

                do {
                    done?(.success(try response.decode(), response))
                } catch let error as OA.Http.Error {
                    done?(.failure(error))
                } catch {
                    done?(.failure(.other(error)))
                }
            }
        }
    }
    public func send<M: Decodable & Sendable>(done: OA.Http.ClosureResponseResultModel<M>? = nil) {
        self.send { (result: OA.Http.Response.ResultModelResp<M>) in
            switch result {
            case .failure(let error): done?(.failure(error)) ?? ()
            case .success(let model, _): done?(.success(model)) ?? ()
            }
        }
    }
    public func send<M: Decodable & Sendable>() async -> OA.Http.Response.ResultModelResp<M> {
        await withCheckedContinuation { [weak self] continuation in
            self?.send { continuation.resume(returning: $0) }
        }
    }
    public func send<M: Decodable & Sendable>() async throws -> (M, OA.Http.Response) {
        try await withCheckedThrowingContinuation { [weak self] continuation in
            self?.send { (result: OA.Http.Response.ResultModelResp<M>) in
                switch result {
                case .failure(let error): continuation.resume(throwing: error)
                case .success(let model, let response): continuation.resume(returning: (model, response))
                }
            }
        }
    }
    public func send<M: Decodable & Sendable>() async throws -> M {
        try await withCheckedThrowingContinuation { [weak self] continuation in
            self?.send { (result: OA.Http.Response.ResultModelResp<M>) in
                switch result {
                case .failure(let error): continuation.resume(throwing: error)
                case .success(let model, _): continuation.resume(returning: model)
                }
            }
        }
    }
}

public extension OA.Http {
    typealias ClosureProgress = @Sendable (Float) -> ()
    typealias ClosureResponseResult = @Sendable (OA.Http.Response.Result) -> ()
    typealias ClosureResponseResultModel<M: Decodable & Sendable> = @Sendable (OA.Http.Response.ResultModel<M>) -> ()
    typealias ClosureResponseResultModelResp<M: Decodable & Sendable> = @Sendable (OA.Http.Response.ResultModelResp<M>) -> ()
    
    public enum Error: Sendable, Swift.Error {
        case `nil`(OA.Http.Error.`Nil`)
        case urlComponents(URL)
        case exec(any Swift.Error)
        case nilResponse
        case not200(OA.Http.Response)
        case methodHead(OA.Http.Response)
        case json(OA.Http.Error.Json, OA.Http.Response)
        case other(Swift.Error)
    }

    public struct Response: Sendable {
        public let code: UInt16
        public let header: [String: String]
        public let payload: Payload
        
        public let mimeType: String?
        public let textEncodingName: String?
        public let suggestedFilename: String?
        public let expectedContentLength: Int64

        public func decode<M: Decodable>() throws -> M {
            guard let json: Any = self.payload.json else {
                throw OA.Http.Error.json(.object, self)
            }
    
            do {
                return try JSONDecoder().decode(M.self, from: try JSONSerialization.data(withJSONObject: json))
            } catch DecodingError.keyNotFound(let key, let context) {
                throw OA.Http.Error.json(.keyNotFound(key, context), self)
            } catch DecodingError.valueNotFound(let type, let context) {
                throw OA.Http.Error.json(.valueNotFound(type, context), self)
            } catch DecodingError.typeMismatch(let type, let context) {
                throw OA.Http.Error.json(.typeMismatch(type, context), self)
            } catch DecodingError.dataCorrupted(let context) {
                throw OA.Http.Error.json(.dataCorrupted(context), self)
            } catch {
                throw OA.Http.Error.json(.decode(error), self)
            }
        }
    }
    
    fileprivate final class _ProgressDelegate: NSObject, URLSessionTaskDelegate {

        private let _progress: OA.Http.ClosureProgress

        init(progress: @escaping OA.Http.ClosureProgress) {
            self._progress = progress
        }
        deinit {
            print("ProgressDelegate deinit")
        }

        public func urlSession(
            _ session: URLSession,
            task: URLSessionTask,
            didSendBodyData bytesSent: Int64,
            totalBytesSent: Int64,
            totalBytesExpectedToSend: Int64) {
                guard totalBytesExpectedToSend > 0 else { return }
            
                self._progress(Float(totalBytesSent) / Float(totalBytesExpectedToSend))
        }
    }
}

public extension OA.Http.Error {
    public enum `Nil`: Sendable {
        case url
        case method
        case data
        case response
    }
    public enum Json: Sendable {
        case object
        case keyNotFound(CodingKey, DecodingError.Context)
        case valueNotFound(Any.Type, DecodingError.Context)
        case typeMismatch(Any.Type, DecodingError.Context)
        case dataCorrupted(DecodingError.Context)
        case decode(Swift.Error)
        public var localizedDescription: String {
            switch self {
            case .object: return "無法轉換 Json 格式"
            case .keyNotFound(let key, let context): return "無法找到 \(key) 這個 Key 的值，錯誤原因：\(context.debugDescription)"
            case .valueNotFound(let type, let context): return "無法找到 \(type) 這個 Type 的值，錯誤原因：\(context.debugDescription)"
            case .typeMismatch(let type, let context): return "無法比對 \(type) 這個 Type 的值，錯誤原因：\(context.debugDescription)"
            case .dataCorrupted(let context): return "資料格式有誤，錯誤原因：\(context.debugDescription)"
            case .decode(let error): return "Decodable 失敗，錯誤原因：\(error.localizedDescription)"
            }
        }
    }
}
public extension OA.Http.Response {
    public enum Result: Sendable {
        case failure(OA.Http.Error)
        case success(OA.Http.Response)
    }
    public enum ResultModelResp<M: Decodable & Sendable>: Sendable {
        case failure(OA.Http.Error)
        case success(M, OA.Http.Response)
    }
    public enum ResultModel<M: Decodable & Sendable>: Sendable {
        case failure(OA.Http.Error)
        case success(M)
    }
    
    public struct Payload: Sendable {
        public let data: Data
        public var text: String { _toString(data: self.data) ?? "" }
        public var json: Any? { try? JSONSerialization.jsonObject(with: self.data, options: []) }
    }
}

public extension OA.Http.Request {
    public enum Method: String {
        case get // 獲取資源
        case post // 提交資料，創建資源或觸發操作
        case put // 更新資源（替換整個資源）
        case delete // 刪除資源
        case head // 獲取資源的標頭，不返回正文
        case options // 詢問伺服器支持哪些方法或功能
        case patch // 對資源進行部分更新
        
        public var isWithoutPayload: Bool { [.get, .head].contains(self) }
    }
    public enum Payload {
        case formEncoded([String?: String?]?)
        case formData([String?: OA.Http.Request.Payload.Column?]?)
        case raw(OA.Http.Request.Payload.Raw?)
    }
}

public extension OA.Http.Request.Payload {
    public enum Raw {
        case text(String?)
        case model(Encodable?)
        case models([Encodable?]?)
    }
    public enum Column {
        case text(String?)
        case file(OA.Http.Request.Payload.Column.File?)
    }
}
public extension OA.Http.Request.Payload.Column {
    public struct File {
        public let mime: String
        public let data: Data?
        public let name: String?
        public init(mime: String, data: Data?, name: String?) {
            self.mime = mime
            self.data = data
            self.name = name
        }
        
        public var sizeBytes: UInt64 {
            .init(self.data?.count ?? 0)
        }
    }
}
