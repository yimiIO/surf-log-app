import Foundation
import Combine

// MARK: - Local Storage Service

class LocalStorageService {
    static let shared = LocalStorageService()
    
    private let cacheQueue = DispatchQueue(label: "com.surflog.cache", attributes: .concurrent)
    private let fileManager = FileManager.default
    
    private var cacheDirectory: URL {
        let paths = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        return paths[0].appendingPathComponent("SurfLogs")
    }
    
    init() {
        createCacheDirectory()
    }
    
    private func createCacheDirectory() {
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }
    
    // MARK: - Cached Logs
    
    func saveLogs(_ logs: [SurfingLog], range: String) {
        cacheQueue.async(flags: .barrier) {
            do {
                let data = try JSONEncoder().encode(logs)
                let url = self.cacheDirectory.appendingPathComponent("logs_\(range).json")
                try data.write(to: url)
            } catch {
                print("保存缓存失败：\(error)")
            }
        }
    }
    
    func loadLogs(range: String) -> [SurfingLog]? {
        var logs: [SurfingLog]?
        
        cacheQueue.sync {
            let url = cacheDirectory.appendingPathComponent("logs_\(range).json")
            guard let data = try? Data(contentsOf: url) else {
                logs = nil
                return
            }
            logs = try? JSONDecoder().decode([SurfingLog].self, from: data)
        }
        
        return logs
    }
    
    func clearLogsCache() {
        cacheQueue.async(flags: .barrier) {
            do {
                let files = try self.fileManager.contentsOfDirectory(at: self.cacheDirectory, includingPropertiesForKeys: nil)
                for file in files where file.pathExtension == "json" {
                    try self.fileManager.removeItem(at: file)
                }
            } catch {
                print("清除缓存失败：\(error)")
            }
        }
    }
    
    // MARK: - Log Detail Cache
    
    func saveLogDetail(_ log: SurfingLog) {
        cacheQueue.async(flags: .barrier) {
            do {
                let data = try JSONEncoder().encode(log)
                let url = self.cacheDirectory.appendingPathComponent("log_\(log.id).json")
                try data.write(to: url)
            } catch {
                print("保存详情缓存失败：\(error)")
            }
        }
    }
    
    func loadLogDetail(id: Int) -> SurfingLog? {
        var log: SurfingLog?
        
        cacheQueue.sync {
            let url = cacheDirectory.appendingPathComponent("log_\(id).json")
            guard let data = try? Data(contentsOf: url) else {
                log = nil
                return
            }
            log = try? JSONDecoder().decode(SurfingLog.self, from: data)
        }
        
        return log
    }
    
    // MARK: - Image Cache
    
    func saveImage(_ data: Data, for url: String) {
        cacheQueue.async(flags: .barrier) {
            let fileName = url.md5() + ".jpg"
            let fileURL = self.cacheDirectory.appendingPathComponent(fileName)
            try? data.write(to: fileURL)
        }
    }
    
    func loadImage(for url: String) -> Data? {
        var imageData: Data?
        
        cacheQueue.sync {
            let fileName = url.md5() + ".jpg"
            let fileURL = cacheDirectory.appendingPathComponent(fileName)
            imageData = try? Data(contentsOf: fileURL)
        }
        
        return imageData
    }
    
    // MARK: - User Preferences
    
    func savePreferredRange(_ range: String) {
        UserDefaults.standard.set(range, forKey: "preferred_range")
    }
    
    func loadPreferredRange() -> String {
        UserDefaults.standard.string(forKey: "preferred_range") ?? "month"
    }
    
    func saveLastSyncDate(_ date: Date) {
        UserDefaults.standard.set(date.timeIntervalSince1970, forKey: "last_sync_date")
    }
    
    func loadLastSyncDate() -> Date? {
        guard let timestamp = UserDefaults.standard.double(forKey: "last_sync_date"),
              timestamp > 0 else {
            return nil
        }
        return Date(timeIntervalSince1970: timestamp)
    }
}

// MARK: - String Extension for MD5

extension String {
    func md5() -> String {
        guard let data = self.data(using: .utf8) else { return self }
        // Simple hash for demo - use CryptoKit in production
        let hash = data.withUnsafeBytes {
            $0.bindMemory(to: UInt8.self).reduce(0) { $0 ^ $1 }
        }
        return String(format: "%02x", hash)
    }
}
