import Foundation
import CoreLocation

/// 位置管理器
/// 负责 GPS 定位、地理编码、距离计算等
@MainActor
class LocationManager: NSObject, ObservableObject {
    static let shared = LocationManager()
    
    private let locationManager = CLLocationManager()
    
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var currentLocation: CLLocation?
    @Published var lastKnownLocation: CLLocation?
    @Published var isUpdatingLocation = false
    @Published var locationError: Error?
    
    // 位置更新回调
    var onLocationUpdate: ((CLLocation) -> Void)?
    var onError: ((Error) -> Void)?
    
    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 5 // 5 米更新一次
    }
    
    // MARK: - 授权请求
    
    /// 请求位置权限
    func requestAuthorization() {
        // 检查当前状态
        switch authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse:
            // 已有权限，开始更新
            startUpdatingLocation()
        case .authorizedAlways:
            startUpdatingLocation()
        case .denied, .restricted:
            print("位置权限被拒绝")
        @unknown default:
            break
        }
    }
    
    /// 请求始终授权（用于后台定位）
    func requestAlwaysAuthorization() {
        locationManager.requestAlwaysAuthorization()
    }
    
    // MARK: - 位置更新控制
    
    /// 开始更新位置
    func startUpdatingLocation() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            print("未授权，无法更新位置")
            return
        }
        
        isUpdatingLocation = true
        locationError = nil
        locationManager.startUpdatingLocation()
        print("开始位置更新")
    }
    
    /// 停止更新位置
    func stopUpdatingLocation() {
        isUpdatingLocation = false
        locationManager.stopUpdatingLocation()
        print("停止位置更新")
    }
    
    /// 获取单次位置
    func getCurrentLocation(timeout: TimeInterval = 10) async throws -> CLLocation {
        return try await withCheckedThrowingContinuation { continuation in
            var hasResponded = false
            
            // 检查是否有足够精度的缓存位置
            if let location = locationManager.location,
               location.horizontalAccuracy <= 100,
               location.timestamp.timeIntervalSinceNow > -30 {
                hasResponded = true
                continuation.resume(returning: location)
                return
            }
            
            // 请求新位置
            let delegate = LocationDelegate(
                onSuccess: { location in
                    guard !hasResponded else { return }
                    hasResponded = true
                    continuation.resume(returning: location)
                },
                onFailure: { error in
                    guard !hasResponded else { return }
                    hasResponded = true
                    continuation.resume(throwing: error)
                }
            )
            
            locationManager.delegate = delegate
            locationManager.startUpdatingLocation()
            
            // 超时处理
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
                guard !hasResponded else { return }
                hasResponded = true
                locationManager.stopUpdatingLocation()
                continuation.resume(throwing: LocationError.timeout)
            }
        }
    }
    
    // MARK: - 地理编码
    
    /// 通过坐标获取地址（逆地理编码）
    func reverseGeocode(latitude: Double, longitude: Double) async throws -> CLPlacemark {
        let location = CLLocation(latitude: latitude, longitude: longitude)
        
        return try await withCheckedThrowingContinuation { continuation in
            let geocoder = CLGeocoder()
            geocoder.reverseGeocodeLocation(location) { placemarks, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let placemark = placemarks?.first {
                    continuation.resume(returning: placemark)
                } else {
                    continuation.resume(throwing: LocationError.geocodingFailed)
                }
            }
        }
    }
    
    /// 通过地址获取坐标（地理编码）
    func geocode(address: String) async throws -> CLLocation {
        return try await withCheckedThrowingContinuation { continuation in
            let geocoder = CLGeocoder()
            geocoder.geocodeAddressString(address) { placemarks, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let placemark = placemarks?.first,
                          let location = placemark.location {
                    continuation.resume(returning: location)
                } else {
                    continuation.resume(throwing: LocationError.geocodingFailed)
                }
            }
        }
    }
    
    // MARK: - 距离计算
    
    /// 计算两点之间的距离（米）
    func distanceBetween(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let start = CLLocation(latitude: lat1, longitude: lon1)
        let end = CLLocation(latitude: lat2, longitude: lon2)
        return start.distance(from: end)
    }
    
    /// 计算两点之间的距离（米）
    func distanceBetween(location1: CLLocation, location2: CLLocation) -> Double {
        return location1.distance(from: location2)
    }
    
    // MARK: - 速度获取
    
    /// 获取当前位置的速度（m/s）
    var currentSpeed: Double {
        return currentLocation?.speed ?? 0
    }
    
    /// 速度是否有效（排除异常值）
    var isSpeedValid: Bool {
        guard let speed = currentLocation?.speed else { return false }
        return speed >= 0 && speed < 100 // 排除异常高速
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        Task { @MainActor in
            self.currentLocation = location
            self.lastKnownLocation = location
            self.onLocationUpdate?(location)
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.locationError = error
            self.onError?(error)
            print("位置更新失败：\(error.localizedDescription)")
        }
    }
    
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            self.authorizationStatus = manager.authorizationStatus
            
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                print("位置权限已授权")
                self.startUpdatingLocation()
            case .denied:
                print("位置权限被拒绝")
            case .restricted:
                print("位置权限受限")
            case .notDetermined:
                break
            @unknown default:
                break
            }
        }
    }
}

// MARK: - 临时位置代理（用于单次定位）

private class LocationDelegate: NSObject, CLLocationManagerDelegate {
    let onSuccess: (CLLocation) -> Void
    let onFailure: (Error) -> Void
    private var hasResponded = false
    
    init(onSuccess: @escaping (CLLocation) -> Void, onFailure: @escaping (Error) -> Void) {
        self.onSuccess = onSuccess
        self.onFailure = onFailure
        super.init()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard !hasResponded, let location = locations.last else { return }
        
        // 检查精度
        if location.horizontalAccuracy <= 100 {
            hasResponded = true
            onSuccess(location)
            manager.stopUpdatingLocation()
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard !hasResponded else { return }
        hasResponded = true
        onFailure(error)
        manager.stopUpdatingLocation()
    }
}

// MARK: - Location Errors

enum LocationError: LocalizedError {
    case timeout
    case geocodingFailed
    case notAuthorized
    case unavailable
    
    var errorDescription: String? {
        switch self {
        case .timeout:
            return "获取位置超时"
        case .geocodingFailed:
            return "地理编码失败"
        case .notAuthorized:
            return "未获得位置权限"
        case .unavailable:
            return "位置服务不可用"
        }
    }
}

// MARK: - Extensions

extension CLAuthorizationStatus {
    var description: String {
        switch self {
        case .notDetermined:
            return "未确定"
        case .authorizedWhenInUse:
            return "使用期间允许"
        case .authorizedAlways:
            return "始终允许"
        case .denied:
            return "已拒绝"
        case .restricted:
            return "受限"
        @unknown default:
            return "未知"
        }
    }
}
