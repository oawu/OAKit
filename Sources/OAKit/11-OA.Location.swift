//
//  11-OA.Location.swift
//  OAKit
//
//  Created by 吳政賢 on 2025/12/24.
//

import CoreLocation
import Combine

public extension OA {
    public actor Location: NSObject {
        public static let Shared = OA.Location()
        private let _manager = CLLocationManager()
        
        public let isRunningBus = CurrentValueSubject<Bool, Never>(false)
        public let statusBus = CurrentValueSubject<CLAuthorizationStatus, Never>(.notDetermined)
        private var _permissionContinuation: CheckedContinuation<Bool, Never>?
        private var _singleLocationContinuation: CheckedContinuation<[CLLocation], Never>?
        private var _locationContinuations: [UUID: AsyncStream<[CLLocation]>.Continuation?] = [:] {
            didSet {
                let count = self._locationContinuations.count
                if count == 0 {
                    Task {
                        await self.stop()
                    }
                }
            }
        }
        
        private override init() {
            super.init()
            // 初始狀態
            if #available(iOS 14.0, *) {
                self.statusBus.send(self._manager.authorizationStatus)
            } else {
                self.statusBus.send(CLLocationManager.authorizationStatus())
            }
            
            self._manager.delegate = self
            self._manager.distanceFilter = kCLDistanceFilterNone
            self._manager.desiredAccuracy = kCLLocationAccuracyBest
            self._manager.allowsBackgroundLocationUpdates = true
            self._manager.pausesLocationUpdatesAutomatically = false
        }
        
        public func requestWhenInUse() async -> Bool {
            let status: CLAuthorizationStatus
            
            if #available(iOS 14.0, *) {
                status = self._manager.authorizationStatus
            } else {
                status = CLLocationManager.authorizationStatus()
            }
            
            if status != .notDetermined {
                return [.authorizedWhenInUse, .authorizedAlways].contains(status)
            }
            
            return await withCheckedContinuation { continuation in
                self._permissionContinuation = continuation
                self._manager.requestWhenInUseAuthorization()
            }
        }
        public func requestAlways() async -> Bool {
            var status: CLAuthorizationStatus
            
            if #available(iOS 14.0, *) {
                status = self._manager.authorizationStatus
            } else {
                status = CLLocationManager.authorizationStatus()
            }
            
            if status == .notDetermined {
                _ = await self.requestWhenInUse()
            }
            
            if #available(iOS 14.0, *) {
                status = self._manager.authorizationStatus
            } else {
                status = CLLocationManager.authorizationStatus()
            }

            if status == .authorizedAlways {
                return true
            }
            
            return await withCheckedContinuation { continuation in
                self._permissionContinuation = continuation
                self._manager.requestAlwaysAuthorization()
            }
        }
        public func start() async -> Bool {
            if (self.isRunningBus.value) {
                return true
            }
            
            let status: CLAuthorizationStatus
            
            if #available(iOS 14.0, *) {
                status = self._manager.authorizationStatus
            } else {
                status = CLLocationManager.authorizationStatus()
            }
            
            guard [.authorizedWhenInUse, .authorizedAlways].contains(status) else { return false }
            self._manager.startUpdatingLocation()
            self.isRunningBus.send(true)
            return true
        }
        public func stop() async -> Bool {
            if (!self.isRunningBus.value) {
                return true
            }
            
            self._manager.stopUpdatingLocation()
            self.isRunningBus.send(false)
            return true
        }
        public func locations() async -> [CLLocation] {
            let hasPermission = await self.requestWhenInUse()
            guard hasPermission else { return [] }

            return await withCheckedContinuation { continuation in
                self._singleLocationContinuation = continuation
                self._manager.requestLocation()
            }
        }
        public func locationUpdates() -> AsyncStream<[CLLocation]> {
            let id = UUID()
            return AsyncStream { continuation in
                self._locationContinuations[id] = continuation
                continuation.onTermination = { @Sendable [weak self] _ in
                    Task { @MainActor in
                        await self?._removeContinuation(id: id)
                    }
                }
            }
        }
    
        private func _updateLocations(_ locations: [CLLocation]) {
            self._singleLocationContinuation?.resume(returning: locations)
            self._singleLocationContinuation = nil
            for continuation in self._locationContinuations.values {
                continuation?.yield(locations)
            }
        }
        private func _updateStatus(_ status: CLAuthorizationStatus) {
            self.statusBus.send(status)

            if status != .notDetermined {
                let success = [.authorizedWhenInUse, .authorizedAlways].contains(status)
                self._permissionContinuation?.resume(returning: success)
                self._permissionContinuation = nil
            }
        }
        private func _removeContinuation(id: UUID) {
            if let locationContinuation = self._locationContinuations[id] {
                locationContinuation?.finish()
            }
            self._locationContinuations.removeValue(forKey: id)
        }
        private func _handleLocationError() {
            self._singleLocationContinuation?.resume(returning: [])
            self._singleLocationContinuation = nil
        }
    }
}

extension OA.Location: CLLocationManagerDelegate {
    @available(iOS 14.0, *) // 定位狀態改變
    @objc nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task {
            await self._updateStatus(status)
        }
    }
    @objc nonisolated public func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        Task {
            await self._updateStatus(status)
        }
    }
    @objc nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task {
            await self._handleLocationError()
        }
    }
    @objc nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard !locations.isEmpty else { return }
        Task {
            await self._updateLocations(locations)
        }
    }
}

extension OA.Location {
    fileprivate struct _Data: Encodable {
        let accH: CLLocationAccuracy?
        let accV: CLLocationAccuracy?
        let accS: CLLocationSpeedAccuracy?
        let accC: CLLocationDirectionAccuracy?

        let lat: CLLocationDegrees?
        let lng: CLLocationDegrees?
        let alt: CLLocationDistance?
        let speed: CLLocationSpeed?
        let course: CLLocationDirection?
        let time: TimeInterval
    }
    public static func toStr(locations: [CLLocation]) -> String {
        let wrapper: [OA.Helper.AnyEncodable] = locations.map { (location: CLLocation) -> OA.Location._Data in
            let accH: CLLocationAccuracy? = location.horizontalAccuracy > 0 ? location.horizontalAccuracy : nil
            let accV: CLLocationAccuracy? = location.verticalAccuracy > 0 ? location.verticalAccuracy : nil
            let accS: CLLocationSpeedAccuracy? = location.speedAccuracy >= 0 ? location.speedAccuracy : nil
            
            let accC: CLLocationDirectionAccuracy?
            if #available(iOS 13.4, *) {
                accC = location.courseAccuracy >= 0 ? location.courseAccuracy : nil
            } else {
                accC = nil
            }

            return .init(
                accH: accH,
                accV: accV,
                accS: accS,
                accC: accC,
                
                lat: accH != nil ? location.coordinate.latitude : nil,
                lng: accH != nil ? location.coordinate.longitude : nil,
                alt: accV != nil ? location.altitude : nil,
                
                speed: accS != nil && location.speed >= 0 ? location.speed : nil,
                course: accC != nil && location.course >= 0 ? location.course : nil,
                
                time: location.timestamp.timeIntervalSince1970
            )
        }.map { OA.Helper.AnyEncodable($0) }
            
        guard let data = try? JSONEncoder().encode(wrapper), let str: String = .init(data: data, encoding: .utf8) else {
            return "[]"
        }
        
        return str
    }
    public static func toStr(status: CLAuthorizationStatus) -> String {
        switch status {
        case .notDetermined: return "notDetermined"
        case .denied: return "denied"
        case .restricted: return "restricted"
        case .authorizedAlways: return "always"
        case .authorizedWhenInUse: return "inUse"
        default: return "other"
        }
    }
}
