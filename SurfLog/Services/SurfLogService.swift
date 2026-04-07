import Foundation

// MARK: - Surf Log Service

class SurfLogService {
    static let shared = SurfLogService()
    private let networkManager = NetworkManager.shared
    
    private let basePath = APIConfig.apiPrefix
    
    // MARK: - Get Log List
    
    func getLogList(
        range: String = "month",
        page: Int = 1,
        per_page: Int = 20
    ) async throws -> LogListResponse {
        try await networkManager.get(
            endpoint: basePath + "/index",
            queryItems: [
                "range": range,
                "page": "\(page)",
                "per_page": "\(per_page)"
            ],
            responseType: LogListResponse.self
        )
    }
    
    // MARK: - Get Log Detail
    
    func getLogDetail(id: Int) async throws -> SurfingLog {
        try await networkManager.get(
            endpoint: basePath + "/view",
            queryItems: ["id": "\(id)"],
            responseType: SurfingLog.self
        )
    }
    
    // MARK: - Create Log
    
    func createLog(request: CreateLogRequest) async throws -> SurfingLog {
        try await networkManager.post(
            endpoint: basePath + "/create",
            body: request,
            responseType: SurfingLog.self
        )
    }
    
    // MARK: - Update Log
    
    func updateLog(id: Int, request: UpdateLogRequest) async throws -> SurfingLog {
        try await networkManager.put(
            endpoint: basePath + "/update",
            body: request,
            responseType: SurfingLog.self
        )
    }
    
    // MARK: - Delete Log
    
    func deleteLog(id: Int) async throws -> Bool {
        let response: Bool = try await networkManager.delete(
            endpoint: basePath + "/delete",
            queryItems: ["id": "\(id)"],
            responseType: Bool.self
        )
        return response
    }
    
    // MARK: - Get Stats
    
    func getStats(range: String = "month") async throws -> SurfStats {
        try await networkManager.get(
            endpoint: basePath + "/stats",
            queryItems: ["range": range],
            responseType: SurfStats.self
        )
    }
    
    // MARK: - Get Share Card
    
    func getShareCard(range: String = "month") async throws -> ShareCard {
        try await networkManager.get(
            endpoint: basePath + "/share-card",
            queryItems: ["range": range],
            responseType: ShareCard.self
        )
    }
    
    // MARK: - Get Map Markers
    
    func getMapMarkers(range: String = "all") async throws -> MapMarkersResponse {
        try await networkManager.get(
            endpoint: basePath + "/map-markers",
            queryItems: ["range": range],
            responseType: MapMarkersResponse.self
        )
    }
}
