import Foundation

// MARK: - Surfing Log Models

struct SurfingLog: Codable, Identifiable {
    let id: Int
    let spot_id: String
    let spot_name: String
    let date: String
    let duration: Int  // 分钟
    let waves: Int
    
    // 可选字段
    let spot_sub: String?
    let spot_latitude: Double?
    let spot_longitude: Double?
    let wave_height: String?
    let current: String?
    let board_type: String?
    let note: String?
    let media: [MediaItem]?
    let level: String?
    let cover: String?
    let is_private: Int
    let status: Int
    
    // 手表/自动记录字段
    let source_type: String?
    let source_device: String?
    let device_model: String?
    let device_os_version: String?
    let app_version: String?
    let tracking_status: String?
    let started_at: Int?
    let ended_at: Int?
    let duration_sec: Int?
    let timezone: String?
    let water_time_sec: Int?
    let total_wave_distance_m: Double?
    let total_wave_time_sec: Int?
    let top_speed_mps: Double?
    let avg_speed_mps: Double?
    let longest_wave_m: Double?
    let best_wave_time_sec: Int?
    let heart_rate_min: Int?
    let heart_rate_avg: Int?
    let heart_rate_max: Int?
    let calories_burned_kcal: Double?
    let paddle_distance_m: Double?
    let paddle_time_sec: Int?
    let paddle_strokes: Int?
    let tide_height_m: Double?
    let tide_stage: String?
    let track_summary_json: String?
    let raw_payload_json: String?
    
    var displayDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let dateObj = formatter.date(from: date) else { return date }
        
        let displayFormatter = DateFormatter()
        displayFormatter.dateFormat = "MM/dd"
        return displayFormatter.string(from: dateObj)
    }
    
    var displayDuration: String {
        "\(duration) 分钟"
    }
    
    var displayWaves: String {
        "\(waves) 浪"
    }
}

struct MediaItem: Codable, Identifiable {
    var id: String { url }
    let url: String
    let type: String  // "image" | "video"
}

// MARK: - Create/Update Log

struct CreateLogRequest: Codable {
    let spot_id: String
    let spot_name: String
    let date: String
    let duration: Int
    let waves: Int
    let spot_sub: String?
    let spot_latitude: Double?
    let spot_longitude: Double?
    let wave_height: String?
    let current: String?
    let board_type: String?
    let note: String?
    let media: [MediaItem]?
    let level: String?
    let cover: String?
    let is_private: Int
    
    // 手表自动记录字段
    let source_type: String?
    let source_device: String?
    let device_model: String?
    let device_os_version: String?
    let app_version: String?
    let tracking_status: String?
    let started_at: Int?
    let ended_at: Int?
    let duration_sec: Int?
    let timezone: String?
    let water_time_sec: Int?
    let total_wave_distance_m: Double?
    let total_wave_time_sec: Int?
    let top_speed_mps: Double?
    let avg_speed_mps: Double?
    let longest_wave_m: Double?
    let best_wave_time_sec: Int?
    let heart_rate_min: Int?
    let heart_rate_avg: Int?
    let heart_rate_max: Int?
    let calories_burned_kcal: Double?
    let paddle_distance_m: Double?
    let paddle_time_sec: Int?
    let paddle_strokes: Int?
    let tide_height_m: Double?
    let tide_stage: String?
    let track_summary_json: String?
    let raw_payload_json: String?
    
    enum CodingKeys: String, CodingKey {
        case spot_id, spot_name, date, duration, waves
        case spot_sub, spot_latitude, spot_longitude
        case wave_height, current, board_type, note, media, level, cover, is_private
        case source_type, source_device, device_model, device_os_version, app_version
        case tracking_status, started_at, ended_at, duration_sec, timezone
        case water_time_sec, total_wave_distance_m, total_wave_time_sec
        case top_speed_mps, avg_speed_mps, longest_wave_m, best_wave_time_sec
        case heart_rate_min, heart_rate_avg, heart_rate_max
        case calories_burned_kcal, paddle_distance_m, paddle_time_sec, paddle_strokes
        case tide_height_m, tide_stage, track_summary_json, raw_payload_json
    }
    
    init(
        spot_id: String,
        spot_name: String,
        date: String,
        duration: Int,
        waves: Int,
        spot_sub: String? = nil,
        spot_latitude: Double? = nil,
        spot_longitude: Double? = nil,
        wave_height: String? = nil,
        current: String? = nil,
        board_type: String? = nil,
        note: String? = nil,
        media: [MediaItem]? = nil,
        level: String? = nil,
        cover: String? = nil,
        is_private: Int = 0,
        watchData: WatchSurfData? = nil
    ) {
        self.spot_id = spot_id
        self.spot_name = spot_name
        self.date = date
        self.duration = duration
        self.waves = waves
        self.spot_sub = spot_sub
        self.spot_latitude = spot_latitude
        self.spot_longitude = spot_longitude
        self.wave_height = wave_height
        self.current = current
        self.board_type = board_type
        self.note = note
        self.media = media
        self.level = level
        self.cover = cover
        self.is_private = is_private
        
        // 手表数据
        self.source_type = watchData?.source_type
        self.source_device = watchData?.source_device
        self.device_model = watchData?.device_model
        self.device_os_version = watchData?.device_os_version
        self.app_version = watchData?.app_version
        self.tracking_status = watchData?.tracking_status
        self.started_at = watchData?.started_at
        self.ended_at = watchData?.ended_at
        self.duration_sec = watchData?.duration_sec
        self.timezone = watchData?.timezone
        self.water_time_sec = watchData?.water_time_sec
        self.total_wave_distance_m = watchData?.total_wave_distance_m
        self.total_wave_time_sec = watchData?.total_wave_time_sec
        self.top_speed_mps = watchData?.top_speed_mps
        self.avg_speed_mps = watchData?.avg_speed_mps
        self.longest_wave_m = watchData?.longest_wave_m
        self.best_wave_time_sec = watchData?.best_wave_time_sec
        self.heart_rate_min = watchData?.heart_rate_min
        self.heart_rate_avg = watchData?.heart_rate_avg
        self.heart_rate_max = watchData?.heart_rate_max
        self.calories_burned_kcal = watchData?.calories_burned_kcal
        self.paddle_distance_m = watchData?.paddle_distance_m
        self.paddle_time_sec = watchData?.paddle_time_sec
        self.paddle_strokes = watchData?.paddle_strokes
        self.tide_height_m = watchData?.tide_height_m
        self.tide_stage = watchData?.tide_stage
        self.track_summary_json = watchData?.track_summary_json
        self.raw_payload_json = watchData?.raw_payload_json
    }
}

struct UpdateLogRequest: Codable {
    let spot_id: String?
    let spot_name: String?
    let date: String?
    let duration: Int?
    let waves: Int?
    let spot_sub: String?
    let spot_latitude: Double?
    let spot_longitude: Double?
    let wave_height: String?
    let current: String?
    let board_type: String?
    let note: String?
    let media: [MediaItem]?
    let level: String?
    let cover: String?
    let is_private: Int?
    
    // 手表数据
    let source_type: String?
    let source_device: String?
    let device_model: String?
    let device_os_version: String?
    let app_version: String?
    let tracking_status: String?
    let started_at: Int?
    let ended_at: Int?
    let duration_sec: Int?
    let timezone: String?
    let water_time_sec: Int?
    let total_wave_distance_m: Double?
    let total_wave_time_sec: Int?
    let top_speed_mps: Double?
    let avg_speed_mps: Double?
    let longest_wave_m: Double?
    let best_wave_time_sec: Int?
    let heart_rate_min: Int?
    let heart_rate_avg: Int?
    let heart_rate_max: Int?
    let calories_burned_kcal: Double?
    let paddle_distance_m: Double?
    let paddle_time_sec: Int?
    let paddle_strokes: Int?
    let tide_height_m: Double?
    let tide_stage: String?
    let track_summary_json: String?
    let raw_payload_json: String?
    
    enum CodingKeys: String, CodingKey {
        case spot_id, spot_name, date, duration, waves
        case spot_sub, spot_latitude, spot_longitude
        case wave_height, current, board_type, note, media, level, cover, is_private
        case source_type, source_device, device_model, device_os_version, app_version
        case tracking_status, started_at, ended_at, duration_sec, timezone
        case water_time_sec, total_wave_distance_m, total_wave_time_sec
        case top_speed_mps, avg_speed_mps, longest_wave_m, best_wave_time_sec
        case heart_rate_min, heart_rate_avg, heart_rate_max
        case calories_burned_kcal, paddle_distance_m, paddle_time_sec, paddle_strokes
        case tide_height_m, tide_stage, track_summary_json, raw_payload_json
    }
}

// MARK: - Watch Data

struct WatchSurfData: Codable {
    let source_type: String
    let source_device: String
    let device_model: String
    let device_os_version: String
    let app_version: String
    let tracking_status: String
    let started_at: Int
    let ended_at: Int
    let duration_sec: Int
    let timezone: String
    let water_time_sec: Int
    let total_wave_distance_m: Double
    let total_wave_time_sec: Int
    let top_speed_mps: Double
    let avg_speed_mps: Double
    let longest_wave_m: Double
    let best_wave_time_sec: Int
    let heart_rate_min: Int
    let heart_rate_avg: Int
    let heart_rate_max: Int
    let calories_burned_kcal: Double
    let paddle_distance_m: Double
    let paddle_time_sec: Int
    let paddle_strokes: Int
    let tide_height_m: Double
    let tide_stage: String
    let track_summary_json: String
    let raw_payload_json: String
    
    static func empty() -> WatchSurfData {
        WatchSurfData(
            source_type: "apple_watch",
            source_device: "apple_watch",
            device_model: "Apple Watch",
            device_os_version: "watchOS 11",
            app_version: "1.0.0",
            tracking_status: "completed",
            started_at: 0,
            ended_at: 0,
            duration_sec: 0,
            timezone: "Asia/Shanghai",
            water_time_sec: 0,
            total_wave_distance_m: 0,
            total_wave_time_sec: 0,
            top_speed_mps: 0,
            avg_speed_mps: 0,
            longest_wave_m: 0,
            best_wave_time_sec: 0,
            heart_rate_min: 0,
            heart_rate_avg: 0,
            heart_rate_max: 0,
            calories_burned_kcal: 0,
            paddle_distance_m: 0,
            paddle_time_sec: 0,
            paddle_strokes: 0,
            tide_height_m: 0,
            tide_stage: "",
            track_summary_json: "{}",
            raw_payload_json: "{}"
        )
    }
}

// MARK: - Stats

struct SurfStats: Codable {
    let sessions: Int
    let sessionsPct: Double
    let hours: Double
    let hoursPct: Double
    let spots: Int
    let spotsAdd: Int
    let waves: Int
    let wavesPct: Double
    let unlockedLevel: String
}

// MARK: - Share Card

struct ShareCard: Codable {
    let milestone: Int
    let totalSessions: Int
    let totalSpots: Int
    let level: String
}

// MARK: - Map Marker

struct MapMarker: Codable {
    let id: Int
    let latitude: Double
    let longitude: Double
    let spot_name: String
    let date: String
    let waves: Int
}

struct MapMarkersResponse: Codable {
    let mapCenter: [Double]
    let mapScale: Int
    let markers: [MapMarker]
    let polyline: [[Double]]?
}

// MARK: - Log List Response

struct LogListResponse: Codable {
    let list: [SurfingLog]
    let pagination: Pagination
}

struct Pagination: Codable {
    let page: Int
    let per_page: Int
    let total: Int
    let total_pages: Int
}
