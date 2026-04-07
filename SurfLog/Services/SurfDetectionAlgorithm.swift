import Foundation
import CoreLocation

/// 冲浪检测算法
/// 基于 GPS、心率、运动数据自动检测冲浪活动
class SurfDetectionAlgorithm {
    static let shared = SurfDetectionAlgorithm()
    
    // 检测阈值配置
    private struct DetectionThresholds {
        // 速度阈值（m/s）
        static let minSurfSpeed: Double = 3.0      // 最小冲浪速度
        static let maxPaddleSpeed: Double = 2.0    // 最大划水速度
        static let minWaveSpeed: Double = 5.0      // 最小乘浪速度
        
        // 时间阈值（秒）
        static let minSessionDuration: Int64 = 300   // 最小会话时长 5 分钟
        static let minWaveDuration: Int64 = 3        // 最小乘浪时长 3 秒
        static let maxWaveDuration: Int64 = 60       // 最大乘浪时长 60 秒
        
        // 距离阈值（米）
        static let minWaveDistance: Double = 30      // 最小乘浪距离
        static let minSessionDistance: Double = 500  // 最小会话距离
        
        // 心率阈值（bpm）
        static let minActiveHeartRate: Int = 90      // 最小活动心率
        static let maxSurfHeartRate: Int = 180       // 最大冲浪心率
        
        // 位置精度（米）
        static let maxLocationAccuracy: Double = 50  // 最大可接受位置误差
    }
    
    // 状态机
    enum SurfState {
        case idle           // 空闲
        case paddling       // 划水
        case waveRiding     // 乘浪
        case resting        // 休息
        
        var description: String {
            switch self {
            case .idle: return "idle"
            case .paddling: return "paddling"
            case .waveRiding: return "wave_riding"
            case .resting: return "resting"
            }
        }
    }
    
    @Published private(set) var currentState: SurfState = .idle
    @Published private(set) var isDetecting = false
    
    // 公开访问器
    public var sessionStartTime: Date? {
        return sessionStartTime
    }
    
    public var detectedWaveCount: Int {
        return detectedWaves.count
    }
    
    // 会话数据
    private var sessionStartTime: Date?
    private var sessionLocations: [CLLocation] = []
    private var sessionHeartRates: [Int] = []
    private var sessionSpeeds: [Double] = []
    
    // 浪数据
    private var currentWaveStartTime: Date?
    private var currentWaveLocations: [CLLocation] = []
    private var currentWaveMaxSpeed: Double = 0
    private var detectedWaves: [WaveData] = []
    
    // 实时数据
    private var currentLocation: CLLocation?
    private var currentHeartRate: Int = 0
    private var currentSpeed: Double = 0
    
    private init() {}
    
    // MARK: - 会话控制
    
    /// 开始检测
    func startDetection() {
        isDetecting = true
        sessionStartTime = Date()
        sessionLocations = []
        sessionHeartRates = []
        sessionSpeeds = []
        detectedWaves = []
        currentState = .idle
        
        print("冲浪检测已启动")
    }
    
    /// 停止检测
    func stopDetection() -> SurfSessionData? {
        isDetecting = false
        
        guard let startTime = sessionStartTime else {
            return nil
        }
        
        let endTime = Date()
        let duration = Int64(endTime.timeIntervalSince(startTime))
        
        // 检查是否达到最小会话时长
        guard duration >= DetectionThresholds.minSessionDuration else {
            print("会话时长不足：\(duration)秒")
            return nil
        }
        
        // 计算统计数据
        let totalDistance = calculateTotalDistance(locations: sessionLocations)
        let avgSpeed = sessionSpeeds.isEmpty ? 0 : sessionSpeeds.reduce(0, +) / Double(sessionSpeeds.count)
        let maxSpeed = sessionSpeeds.max() ?? 0
        let avgHeartRate = sessionHeartRates.isEmpty ? 0 : Int(Double(sessionHeartRates.reduce(0, +)) / Double(sessionHeartRates.count))
        let maxHeartRate = sessionHeartRates.max() ?? 0
        let calories = estimateCalories(duration: duration, avgHeartRate: avgHeartRate)
        
        // 计算水上时间
        let waterTime = detectedWaves.reduce(0) { $0 + $1.duration }
        
        // 创建会话数据
        let sessionData = SurfSessionData(
            startedAt: Int64(startTime.timeIntervalSince1970),
            endedAt: Int64(endTime.timeIntervalSince1970),
            durationSec: duration,
            waterTimeSec: waterTime,
            totalWaveDistance: detectedWaves.reduce(0) { $0 + $1.distance },
            totalWaveTime: waterTime,
            topSpeed: maxSpeed,
            avgSpeed: avgSpeed,
            longestWave: detectedWaves.max(by: { $0.distance < $1.distance })?.distance ?? 0,
            bestWaveTime: detectedWaves.max(by: { $0.duration < $1.duration })?.duration ?? 0,
            waveCount: detectedWaves.count,
            heartRateMin: sessionHeartRates.min() ?? 0,
            heartRateAvg: avgHeartRate,
            heartRateMax: maxHeartRate,
            caloriesBurned: calories,
            paddleDistance: totalDistance - detectedWaves.reduce(0) { $0 + $1.distance },
            trackPoints: sessionLocations.map { TrackPoint(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude, timestamp: Int64($0.timestamp.timeIntervalSince1970), speed: $0.speed) }
        )
        
        print("冲浪检测已停止，检测到 \(detectedWaves.count) 个浪")
        
        // 重置状态
        resetSession()
        
        return sessionData
    }
    
    /// 重置会话
    private func resetSession() {
        sessionStartTime = nil
        sessionLocations = []
        sessionHeartRates = []
        sessionSpeeds = []
        currentWaveStartTime = nil
        currentWaveLocations = []
        detectedWaves = []
        currentState = .idle
    }
    
    // MARK: - 数据更新
    
    /// 更新位置数据
    func updateLocation(_ location: CLLocation) {
        guard isDetecting else { return }
        
        // 检查位置精度
        guard location.horizontalAccuracy <= DetectionThresholds.maxLocationAccuracy else {
            return
        }
        
        currentLocation = location
        currentSpeed = location.speed >= 0 ? location.speed : 0
        
        sessionLocations.append(location)
        sessionSpeeds.append(currentSpeed)
        
        // 状态机处理
        processStateUpdate()
    }
    
    /// 更新心率数据
    func updateHeartRate(_ heartRate: Int) {
        guard isDetecting else { return }
        guard heartRate > 0 && heartRate < 250 else { return }
        
        currentHeartRate = heartRate
        sessionHeartRates.append(heartRate)
    }
    
    // MARK: - 状态机处理
    
    private func processStateUpdate() {
        let oldState = currentState
        
        switch currentState {
        case .idle:
            // 从空闲状态检测是否开始划水或乘浪
            if currentSpeed >= DetectionThresholds.minWaveSpeed {
                // 高速 - 可能是乘浪
                startWaveRiding()
            } else if currentSpeed >= DetectionThresholds.minSurfSpeed {
                // 中速 - 划水
                startPaddling()
            }
            
        case .paddling:
            // 划水状态检测是否乘浪
            if currentSpeed >= DetectionThresholds.minWaveSpeed {
                startWaveRiding()
            } else if currentSpeed < DetectionThresholds.maxPaddleSpeed * 0.5 {
                // 速度很慢 - 休息
                startResting()
            }
            
        case .waveRiding:
            // 乘浪状态检测是否结束
            if currentSpeed < DetectionThresholds.minSurfSpeed {
                endWaveRiding()
            }
            
        case .resting:
            // 休息状态检测是否重新开始
            if currentSpeed >= DetectionThresholds.minSurfSpeed {
                startPaddling()
            }
        }
        
        if oldState != currentState {
            print("状态变化：\(oldState.description) -> \(currentState.description)")
        }
    }
    
    // MARK: - 状态转换
    
    private func startPaddling() {
        currentState = .paddling
        print("开始划水，速度：\(String(format: "%.1f", currentSpeed)) m/s")
    }
    
    private func startWaveRiding() {
        currentState = .waveRiding
        currentWaveStartTime = Date()
        currentWaveLocations = []
        currentWaveMaxSpeed = currentSpeed
        
        if let location = currentLocation {
            currentWaveLocations.append(location)
        }
        
        print("开始乘浪，速度：\(String(format: "%.1f", currentSpeed)) m/s")
    }
    
    private func endWaveRiding() {
        guard let startTime = currentWaveStartTime else {
            currentState = .idle
            return
        }
        
        let endTime = Date()
        let duration = Int64(endTime.timeIntervalSince(startTime))
        
        // 检查是否达到最小浪时长
        guard duration >= DetectionThresholds.minWaveDuration else {
            currentState = .idle
            currentWaveStartTime = nil
            return
        }
        
        // 计算浪距离
        let distance = calculateTotalDistance(locations: currentWaveLocations)
        
        // 检查是否达到最小浪距离
        guard distance >= DetectionThresholds.minWaveDistance else {
            currentState = .idle
            currentWaveStartTime = nil
            return
        }
        
        // 保存浪数据
        let wave = WaveData(
            startTime: startTime,
            endTime: endTime,
            duration: duration,
            distance: distance,
            maxSpeed: currentWaveMaxSpeed
        )
        
        detectedWaves.append(wave)
        
        currentState = .idle
        currentWaveStartTime = nil
        currentWaveLocations = []
        
        print("乘浪结束，时长：\(duration)秒，距离：\(String(format: "%.1f", distance))米")
    }
    
    private func startResting() {
        currentState = .resting
        print("进入休息状态")
    }
    
    // MARK: - 计算辅助方法
    
    /// 计算总距离
    private func calculateTotalDistance(locations: [CLLocation]) -> Double {
        guard locations.count > 1 else { return 0 }
        
        var total = 0.0
        for i in 1..<locations.count {
            total += locations[i-1].distance(from: locations[i])
        }
        
        return total
    }
    
    /// 估算卡路里消耗
    private func estimateCalories(duration: Int64, avgHeartRate: Int) -> Double {
        // 简化的卡路里估算公式
        // 实际应用中应该使用更精确的公式（考虑体重、年龄等）
        let durationMin = Double(duration) / 60.0
        let met: Double = 8.0 // 冲浪的 MET 值约为 8
        let weightKg: Double = 70.0 // 假设体重 70kg
        
        // 卡路里 = MET × 体重 (kg) × 时间 (小时)
        let calories = met * weightKg * (durationMin / 60.0)
        
        return calories
    }
    
    // MARK: - 数据模型
    
    struct WaveData {
        let startTime: Date
        let endTime: Date
        let duration: Int64
        let distance: Double
        let maxSpeed: Double
    }
    
    struct SurfSessionData {
        let startedAt: Int64
        let endedAt: Int64
        let durationSec: Int64
        let waterTimeSec: Int64
        let totalWaveDistance: Double
        let totalWaveTime: Int64
        let topSpeed: Double
        let avgSpeed: Double
        let longestWave: Double
        let bestWaveTime: Int64
        let waveCount: Int
        let heartRateMin: Int
        let heartRateAvg: Int
        let heartRateMax: Int
        let caloriesBurned: Double
        let paddleDistance: Double
        let trackPoints: [TrackPoint]
        
        /// 转换为 WatchSurfData
        func toWatchSurfData() -> WatchSurfData {
            return WatchSurfData(
                source_type: "watch",
                source_device: "Apple Watch",
                device_model: "", // 由设备填充
                device_os_version: "", // 由设备填充
                app_version: "", // 由设备填充
                tracking_status: "completed",
                started_at: startedAt,
                ended_at: endedAt,
                duration_sec: durationSec,
                timezone: TimeZone.current.identifier,
                water_time_sec: waterTimeSec,
                total_wave_distance_m: totalWaveDistance,
                total_wave_time_sec: totalWaveTime,
                top_speed_mps: topSpeed,
                avg_speed_mps: avgSpeed,
                longest_wave_m: longestWave,
                best_wave_time_sec: bestWaveTime,
                heart_rate_min: heartRateMin,
                heart_rate_avg: heartRateAvg,
                heart_rate_max: heartRateMax,
                calories_burned_kcal: caloriesBurned,
                paddle_distance_m: paddleDistance,
                paddle_time_sec: durationSec - waterTimeSec,
                paddle_strokes: 0, // 需要动作传感器数据
                tide_height_m: 0, // 需要潮汐 API
                tide_stage: "", // 需要潮汐 API
                track_summary_json: generateTrackSummary(),
                raw_payload_json: "{}"
            )
        }
        
        private func generateTrackSummary() -> String {
            // 生成轨迹摘要 JSON
            let summary: [String: Any] = [
                "total_points": trackPoints.count,
                "start_location": trackPoints.first.map { ["lat": $0.latitude, "lng": $0.longitude] },
                "end_location": trackPoints.last.map { ["lat": $0.latitude, "lng": $0.longitude] }
            ]
            
            if let data = try? JSONSerialization.data(withJSONObject: summary),
               let json = String(data: data, encoding: .utf8) {
                return json
            }
            
            return "{}"
        }
    }
    
    struct TrackPoint {
        let latitude: Double
        let longitude: Double
        let timestamp: Int64
        let speed: Double
    }
}
