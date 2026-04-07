import Foundation
import WatchKit
import HealthKit
import CoreLocation
import Combine

/// Watch 会话管理器
/// 管理 Watch 端的传感器数据采集和同步
@MainActor
class WatchSessionManager: ObservableObject {
    static let shared = WatchSessionManager()
    
    // 管理器实例
    private let healthKitManager = HealthKitManager()
    private let locationManager = LocationManager()
    private let connectivityManager = WatchConnectivityManager.shared
    private let surfDetector = SurfDetectionAlgorithm.shared
    
    // 状态
    @Published var isSessionActive = false
    @Published var isDetecting = false
    @Published var currentSessionDuration: Int64 = 0
    @Published var currentWaveCount: Int = 0
    @Published var currentHeartRate: Int = 0
    @Published var currentSpeed: Double = 0
    @Published var sessionMessage: String = "准备开始"
    
    // 定时器
    private var sessionTimer: Timer?
    private var syncTimer: Timer?
    
    private init() {
        setupConnectivityCallbacks()
    }
    
    // MARK: - 初始化
    
    /// 请求所有必要权限
    func requestAllPermissions() async {
        // HealthKit 授权
        do {
            let granted = try await healthKitManager.requestAuthorization()
            if granted {
                print("HealthKit 授权成功")
            }
        } catch {
            print("HealthKit 授权失败：\(error)")
        }
        
        // 位置授权
        locationManager.requestAuthorization()
        
        // 激活 WatchConnectivity
        if WCSession.isSupported() {
            WCSession.default.activate()
        }
    }
    
    // MARK: - 连接回调设置
    
    private func setupConnectivityCallbacks() {
        connectivityManager.onReceiveMessage = { [weak self] message in
            Task { @MainActor in
                self?.handleiPhoneMessage(message)
            }
        }
    }
    
    // MARK: - 会话控制
    
    /// 开始冲浪会话
    func startSession() {
        guard !isSessionActive else {
            sessionMessage = "会话已在进行中"
            return
        }
        
        print("开始冲浪会话")
        isSessionActive = true
        isDetecting = true
        sessionMessage = "检测中..."
        
        // 启动传感器
        healthKitManager.startHeartRateMonitoring()
        locationManager.startUpdatingLocation()
        
        // 启动检测算法
        surfDetector.startDetection()
        
        // 启动会话计时器
        sessionTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateSessionStats()
            }
        }
        
        // 启动同步计时器（每 5 秒同步一次）
        syncTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.syncToiPhone()
            }
        }
        
        sessionMessage = "会话进行中"
    }
    
    /// 结束冲浪会话
    func endSession() async {
        guard isSessionActive else {
            sessionMessage = "没有进行中的会话"
            return
        }
        
        print("结束冲浪会话")
        isSessionActive = false
        isDetecting = false
        sessionMessage = "保存中..."
        
        // 停止计时器
        sessionTimer?.invalidate()
        sessionTimer = nil
        syncTimer?.invalidate()
        syncTimer = nil
        
        // 停止传感器
        healthKitManager.stopHeartRateMonitoring()
        locationManager.stopUpdatingLocation()
        
        // 获取检测结果
        if let sessionData = surfDetector.stopDetection() {
            // 转换为 WatchSurfData
            let surfData = sessionData.toWatchSurfData()
            
            // 发送到 iPhone
            do {
                try await connectivityManager.sendSurfData(surfData)
                sessionMessage = "已同步到 iPhone"
                
                // 延迟重置
                try await Task.sleep(nanoseconds: 2_000_000_000)
                
            } catch {
                print("同步失败：\(error)")
                sessionMessage = "同步失败"
            }
        } else {
            sessionMessage = "会话太短，未保存"
        }
        
        // 重置状态
        resetSessionState()
    }
    
    /// 重置会话状态
    private func resetSessionState() {
        currentSessionDuration = 0
        currentWaveCount = 0
        currentHeartRate = 0
        currentSpeed = 0
        sessionMessage = "准备开始"
    }
    
    // MARK: - 实时更新
    
    private func updateSessionStats() {
        guard isSessionActive else { return }
        
        // 更新会话时长
        if let startTime = surfDetector.sessionStartTime {
            currentSessionDuration = Int64(Date().timeIntervalSince(startTime))
        }
        
        // 更新心率
        currentHeartRate = healthKitManager.currentHeartRate
        surfDetector.updateHeartRate(currentHeartRate)
        
        // 更新位置
        if let location = locationManager.currentLocation {
            currentSpeed = location.speed >= 0 ? location.speed : 0
            surfDetector.updateLocation(location)
        }
        
        // 更新浪数
        currentWaveCount = surfDetector.detectedWaveCount
    }
    
    // MARK: - 同步到 iPhone
    
    private func syncToiPhone() {
        guard isSessionActive else { return }
        
        // 创建实时状态数据
        let statusData: [String: Any] = [
            "type": "sessionStatus",
            "is_active": isSessionActive,
            "duration": currentSessionDuration,
            "heart_rate": currentHeartRate,
            "speed": currentSpeed,
            "wave_count": currentWaveCount
        ]
        
        Task {
            do {
                try await connectivityManager.sendMessage(statusData)
            } catch {
                print("状态同步失败：\(error)")
            }
        }
    }
    
    // MARK: - 处理 iPhone 消息
    
    private func handleiPhoneMessage(_ message: [String: Any]) {
        guard let type = message["type"] as? String else { return }
        
        switch type {
        case "ack":
            print("iPhone 已确认")
        case "requestStatus":
            syncToiPhone()
        default:
            print("收到未知消息类型：\(type)")
        }
    }
}
