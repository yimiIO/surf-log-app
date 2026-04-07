import Foundation
import WatchConnectivity

/// WatchConnectivity 管理器
/// 负责 Watch 与 iPhone 之间的数据同步
class WatchConnectivityManager: NSObject, ObservableObject {
    static let shared = WatchConnectivityManager()
    
    @Published var isConnected = false
    @Published var isReachable = false
    @Published var lastSyncTime: Date?
    
    // 数据接收回调
    var onReceiveSurfData: ((WatchSurfData) -> Void)?
    var onReceiveMessage: (([String: Any]) -> Void)?
    
    private var session: WCSession {
        return WCSession.default
    }
    
    private override init() {
        super.init()
        
        if WCSession.isSupported() {
            session.delegate = self
        }
    }
    
    // MARK: - 连接状态
    
    /// 检查连接状态
    func updateConnectionState() {
        isConnected = session.activationState == .activated
        isReachable = session.isReachable
    }
    
    // MARK: - 发送数据到 iPhone
    
    /// 发送冲浪数据到 iPhone
    func sendSurfData(_ data: WatchSurfData) async throws {
        guard session.activationState == .activated else {
            throw WatchConnectivityError.notActivated
        }
        
        // 转换为字典
        let dictionary: [String: Any] = [
            "type": "surfData",
            "data": data.toDictionary()
        ]
        
        // 优先使用 sendMessage（实时）
        if session.isReachable {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                session.sendMessage(dictionary, replyHandler: { _ in
                    continuation.resume(returning: ())
                }, errorHandler: { error in
                    continuation.resume(throwing: error)
                })
            }
            print("冲浪数据已发送到 iPhone")
        } else {
            // 使用 transferUserInfo（后台）
            session.transferUserInfo(dictionary)
            print("冲浪数据已加入传输队列")
        }
    }
    
    /// 发送消息到 iPhone
    func sendMessage(_ message: [String: Any]) async throws {
        guard session.activationState == .activated else {
            throw WatchConnectivityError.notActivated
        }
        
        if session.isReachable {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                session.sendMessage(message, replyHandler: { _ in
                    continuation.resume(returning: ())
                }, errorHandler: { error in
                    continuation.resume(throwing: error)
                })
            }
        } else {
            // 使用应用上下文
            session.setApplicationContext(message)
        }
    }
    
    /// 传输文件（如轨迹数据）
    func transferFile(fileURL: URL, metadata: [String: Any]?) {
        guard session.activationState == .activated else {
            print("会话未激活")
            return
        }
        
        let fileTransfer = session.transferFile(fileURL, metadata: metadata)
        print("文件传输开始：\(fileTransfer.fileURL)")
    }
    
    // MARK: - 从 iPhone 接收数据
    
    /// 请求最新数据
    func requestLatestData() {
        guard session.isReachable else {
            print("iPhone 不可达")
            return
        }
        
        let message: [String: Any] = [
            "type": "requestLatestData"
        ]
        
        session.sendMessage(message, replyHandler: { response in
            print("收到 iPhone 响应：\(response)")
        }, errorHandler: { error in
            print("请求失败：\(error)")
        })
    }
}

// MARK: - WCSessionDelegate

extension WatchConnectivityManager: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            self.isConnected = activationState == .activated
            self.isReachable = session.isReachable
            
            if let error = error {
                print("WatchConnectivity 激活失败：\(error)")
            } else {
                print("WatchConnectivity 已激活：\(activationState)")
            }
        }
    }
    
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {
        print("WatchConnectivity 会话变为非活跃")
    }
    
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        print("WatchConnectivity 会话已停用")
        session.activate()
    }
    
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        DispatchQueue.main.async {
            print("收到消息：\(message)")
            self.onReceiveMessage?(message)
        }
    }
    
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        DispatchQueue.main.async {
            print("收到用户信息：\(userInfo)")
            self.lastSyncTime = Date()
            
            // 处理冲浪数据
            if let type = userInfo["type"] as? String,
               type == "surfData",
               let dataDict = userInfo["data"] as? [String: Any],
               let surfData = WatchSurfData.fromDictionary(dataDict) {
                self.onReceiveSurfData?(surfData)
            }
        }
    }
    
    nonisolated func session(_ session: WCSession, didReceive file: WCSessionFile) {
        print("收到文件：\(file.fileURL)")
        // 处理文件传输
    }
}

// MARK: - WatchSurfData 扩展

extension WatchSurfData {
    /// 转换为字典
    func toDictionary() -> [String: Any] {
        return [
            "source_type": source_type,
            "source_device": source_device,
            "device_model": device_model,
            "device_os_version": device_os_version,
            "app_version": app_version,
            "tracking_status": tracking_status,
            "started_at": started_at,
            "ended_at": ended_at,
            "duration_sec": duration_sec,
            "timezone": timezone,
            "water_time_sec": water_time_sec,
            "total_wave_distance_m": total_wave_distance_m,
            "total_wave_time_sec": total_wave_time_sec,
            "top_speed_mps": top_speed_mps,
            "avg_speed_mps": avg_speed_mps,
            "longest_wave_m": longest_wave_m,
            "best_wave_time_sec": best_wave_time_sec,
            "heart_rate_min": heart_rate_min,
            "heart_rate_avg": heart_rate_avg,
            "heart_rate_max": heart_rate_max,
            "calories_burned_kcal": calories_burned_kcal,
            "paddle_distance_m": paddle_distance_m,
            "paddle_time_sec": paddle_time_sec,
            "paddle_strokes": paddle_strokes,
            "tide_height_m": tide_height_m,
            "tide_stage": tide_stage,
            "track_summary_json": track_summary_json,
            "raw_payload_json": raw_payload_json
        ]
    }
    
    /// 从字典创建
    static func fromDictionary(_ dict: [String: Any]) -> WatchSurfData? {
        return WatchSurfData(
            source_type: dict["source_type"] as? String ?? "watch",
            source_device: dict["source_device"] as? String ?? "Apple Watch",
            device_model: dict["device_model"] as? String ?? "",
            device_os_version: dict["device_os_version"] as? String ?? "",
            app_version: dict["app_version"] as? String ?? "",
            tracking_status: dict["tracking_status"] as? String ?? "",
            started_at: dict["started_at"] as? Int64 ?? 0,
            ended_at: dict["ended_at"] as? Int64 ?? 0,
            duration_sec: dict["duration_sec"] as? Int64 ?? 0,
            timezone: dict["timezone"] as? String ?? "",
            water_time_sec: dict["water_time_sec"] as? Int64 ?? 0,
            total_wave_distance_m: dict["total_wave_distance_m"] as? Double ?? 0,
            total_wave_time_sec: dict["total_wave_time_sec"] as? Int64 ?? 0,
            top_speed_mps: dict["top_speed_mps"] as? Double ?? 0,
            avg_speed_mps: dict["avg_speed_mps"] as? Double ?? 0,
            longest_wave_m: dict["longest_wave_m"] as? Double ?? 0,
            best_wave_time_sec: dict["best_wave_time_sec"] as? Int64 ?? 0,
            heart_rate_min: dict["heart_rate_min"] as? Int ?? 0,
            heart_rate_avg: dict["heart_rate_avg"] as? Int ?? 0,
            heart_rate_max: dict["heart_rate_max"] as? Int ?? 0,
            calories_burned_kcal: dict["calories_burned_kcal"] as? Double ?? 0,
            paddle_distance_m: dict["paddle_distance_m"] as? Double ?? 0,
            paddle_time_sec: dict["paddle_time_sec"] as? Int64 ?? 0,
            paddle_strokes: dict["paddle_strokes"] as? Int ?? 0,
            tide_height_m: dict["tide_height_m"] as? Double ?? 0,
            tide_stage: dict["tide_stage"] as? String ?? "",
            track_summary_json: dict["track_summary_json"] as? String ?? "{}",
            raw_payload_json: dict["raw_payload_json"] as? String ?? "{}"
        )
    }
}

// MARK: - Errors

enum WatchConnectivityError: LocalizedError {
    case notSupported
    case notActivated
    case notReachable
    case transferFailed
    
    var errorDescription: String? {
        switch self {
        case .notSupported:
            return "WatchConnectivity 不支持"
        case .notActivated:
            return "会话未激活"
        case .notReachable:
            return "设备不可达"
        case .transferFailed:
            return "传输失败"
        }
    }
}
