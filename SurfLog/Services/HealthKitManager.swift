import Foundation
import HealthKit
import Combine

/// HealthKit 数据管理器
/// 负责读取和写入健康数据（心率、卡路里、运动等）
@MainActor
class HealthKitManager: ObservableObject {
    static let shared = HealthKitManager()
    
    private let healthStore = HKHealthStore()
    @Published var isAuthorized = false
    @Published var currentHeartRate: Double = 0
    @Published var caloriesToday: Double = 0
    
    // 需要读取的数据类型
    private var readTypes: Set<HKObjectType> {
        [
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.workoutType()
        ]
    }
    
    // 需要写入的数据类型（冲浪运动）
    private var shareTypes: Set<HKSampleType> {
        [
            HKObjectType.workoutType()
        ]
    }
    
    private var heartRateQuery: HKAnchoredObjectQuery?
    private var heartRateObserver: HKObserverQuery?
    
    private init() {}
    
    // MARK: - 授权请求
    
    /// 请求 HealthKit 授权
    func requestAuthorization() async throws -> Bool {
        // 检查是否可用
        guard HKHealthStore.isHealthDataAvailable() else {
            print("HealthKit 不可用")
            return false
        }
        
        do {
            // iOS 16+ 使用异步授权
            if #available(iOS 16.0, watchOS 9.0, *) {
                try await healthStore.requestAuthorization(toShare: shareTypes, read: readTypes)
            } else {
                // 旧版本使用 completion handler
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                    healthStore.requestAuthorization(toShare: shareTypes, read: readTypes) { success, error in
                        if let error = error {
                            continuation.resume(throwing: error)
                        } else if success {
                            continuation.resume(returning: ())
                        } else {
                            continuation.resume(throwing: HealthKitError.authorizationFailed)
                        }
                    }
                }
            }
            
            isAuthorized = true
            print("HealthKit 授权成功")
            return true
            
        } catch {
            print("HealthKit 授权失败：\(error)")
            isAuthorized = false
            throw error
        }
    }
    
    // MARK: - 心率监测
    
    /// 启动实时心率监测
    func startHeartRateMonitoring() {
        guard isAuthorized else {
            print("未授权，无法监测心率")
            return
        }
        
        // 创建锚点查询以获取实时心率
        let sampleType = HKQuantityType.quantityType(forIdentifier: .heartRate)!
        
        heartRateQuery = HKAnchoredObjectQuery(
            type: sampleType,
            predicate: nil,
            anchor: HKQueryAnchor(fromValue: Int(HKAnchoredObjectQueryNoAnchor)),
            limit: HKObjectQueryNoLimit,
            resultsHandler: { [weak self] _, samples, _, _, _ in
                guard let self = self else { return }
                self.handleHeartRateSamples(samples)
            }
        )
        
        // 设置更新处理器
        heartRateQuery?.updateHandler = { [weak self] _, samples, _, _, _ in
            guard let self = self else { return }
            self.handleHeartRateSamples(samples)
        }
        
        healthStore.execute(heartRateQuery!)
        
        // 同时创建观察者查询以检测新数据
        heartRateObserver = HKObserverQuery(sampleType: sampleType, predicate: nil) { [weak self] _, completionHandler, _ in
            guard let self = self else {
                completionHandler()
                return
            }
            
            // 获取最新的心率数据
            let sortDescriptor = NSSortDescriptor(key: HKSampleKeyStartDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: sampleType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, _ in
                self.handleHeartRateSamples(samples)
            }
            
            self.healthStore.execute(query)
            completionHandler()
        }
        
        healthStore.execute(heartRateObserver!)
    }
    
    /// 停止心率监测
    func stopHeartRateMonitoring() {
        if let query = heartRateQuery {
            healthStore.stop(query)
            heartRateQuery = nil
        }
        
        if let observer = heartRateObserver {
            healthStore.stop(observer)
            heartRateObserver = nil
        }
    }
    
    private func handleHeartRateSamples(_ samples: [HKSample]?) {
        guard let samples = samples as? [HKQuantitySample] else { return }
        
        for sample in samples {
            let heartRate = sample.quantity.doubleValue(for: HKUnit(from: "count/min"))
            Task { @MainActor in
                currentHeartRate = heartRate
            }
        }
    }
    
    // MARK: - 查询历史数据
    
    /// 查询指定时间段内的心率数据
    func fetchHeartRateSamples(from startDate: Date, to endDate: Date) async throws -> [HKQuantitySample] {
        guard isAuthorized else {
            throw HealthKitError.notAuthorized
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            let sampleType = HKQuantityType.quantityType(forIdentifier: .heartRate)!
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
            
            let sortDescriptor = NSSortDescriptor(key: HKSampleKeyStartDate, ascending: true)
            
            let query = HKSampleQuery(
                sampleType: sampleType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: samples as? [HKQuantitySample] ?? [])
                }
            }
            
            healthStore.execute(query)
        }
    }
    
    /// 查询指定时间段内的卡路里消耗
    func fetchCaloriesBurned(from startDate: Date, to endDate: Date) async throws -> Double {
        guard isAuthorized else {
            throw HealthKitError.notAuthorized
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            let sampleType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
            
            let query = HKStatisticsQuery(
                quantityType: sampleType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    let value = result?.sumQuantity()?.doubleValue(for: HKUnit.kilocalorie()) ?? 0
                    continuation.resume(returning: value)
                }
            }
            
            healthStore.execute(query)
        }
    }
    
    /// 查询步行/跑步距离
    func fetchDistance(from startDate: Date, to endDate: Date) async throws -> Double {
        guard isAuthorized else {
            throw HealthKitError.notAuthorized
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            let sampleType = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)!
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
            
            let query = HKStatisticsQuery(
                quantityType: sampleType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    let value = result?.sumQuantity()?.doubleValue(for: HKUnit.meter()) ?? 0
                    continuation.resume(returning: value)
                }
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - 保存冲浪运动
    
    /// 保存冲浪运动到 HealthKit
    func saveSurfWorkout(
        startDate: Date,
        endDate: Date,
        duration: TimeInterval,
        calories: Double,
        distance: Double,
        averageHeartRate: Double?,
        maximumHeartRate: Double?
    ) async throws {
        guard isAuthorized else {
            throw HealthKitError.notAuthorized
        }
        
        // 创建冲浪运动（使用其他运动类型，因为 watchOS 没有专门的冲浪类型）
        let workoutType = HKWorkoutActivityType.other
        let metadata: [String: Any] = [
            "HKExternalUUID": UUID().uuidString,
            "HKIndoorWorkout": false,
            "HKUserMotionContext": "outdoor"
        ]
        
        let workout = HKWorkout(
            activityType: workoutType,
            startDate: startDate,
            endDate: endDate,
            duration: duration,
            totalEnergyBurned: HKQuantity(unit: .kilocalorie(), doubleValue: calories),
            totalDistance: HKQuantity(unit: .meter(), doubleValue: distance),
            metadata: metadata
        )
        
        // 保存运动
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            healthStore.save(workout) { success, error in
                if success {
                    continuation.resume(returning: ())
                } else {
                    continuation.resume(throwing: error ?? HealthKitError.saveFailed)
                }
            }
        }
        
        // 保存心率样本（如果有）
        if let avgHR = averageHeartRate, let maxHR = maximumHeartRate {
            let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate)!
            
            let avgSample = HKQuantitySample(
                type: heartRateType,
                quantity: HKQuantity(unit: HKUnit(from: "count/min"), doubleValue: avgHR),
                start: startDate,
                end: endDate,
                metadata: ["HKHeartRateMeanType": HKHeartRateMeanType.arithmeticMean.rawValue]
            )
            
            let maxSample = HKQuantitySample(
                type: heartRateType,
                quantity: HKQuantity(unit: HKUnit(from: "count/min"), doubleValue: maxHR),
                start: startDate,
                end: endDate,
                metadata: ["HKHeartRateMeanType": HKHeartRateMeanType.maximum.rawValue]
            )
            
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                healthStore.save([avgSample, maxSample]) { success, error in
                    if success {
                        continuation.resume(returning: ())
                    } else {
                        continuation.resume(throwing: error ?? HealthKitError.saveFailed)
                    }
                }
            }
        }
        
        print("冲浪运动已保存到 HealthKit")
    }
    
    // MARK: - 权限检查
    
    /// 检查心率权限状态
    func checkHeartRateAuthorization() -> HKAuthorizationStatus {
        guard let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate) else {
            return .notDetermined
        }
        return healthStore.authorizationStatus(for: heartRateType)
    }
    
    /// 检查运动权限状态
    func checkWorkoutAuthorization() -> HKAuthorizationStatus {
        return healthStore.authorizationStatus(for: HKObjectType.workoutType())
    }
}

// MARK: - HealthKit Errors

enum HealthKitError: LocalizedError {
    case notAvailable
    case authorizationFailed
    case notAuthorized
    case saveFailed
    case queryFailed
    
    var errorDescription: String? {
        switch self {
        case .notAvailable:
            return "HealthKit 在此设备上不可用"
        case .authorizationFailed:
            return "HealthKit 授权失败"
        case .notAuthorized:
            return "未获得 HealthKit 授权"
        case .saveFailed:
            return "保存数据失败"
        case .queryFailed:
            return "查询数据失败"
        }
    }
}
