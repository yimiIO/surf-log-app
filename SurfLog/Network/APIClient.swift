import Foundation

// MARK: - API Configuration

enum APIConfig {
    static let baseURL = "https://your-api-domain.com"
    static let apiPrefix = "/api/tiny-subscribe/v1/member/surfing-log"
    static let accessToken = UserDefaults.standard.string(forKey: "access_token") ?? ""
}

// MARK: - Network Error

enum NetworkError: LocalizedError {
    case invalidURL
    case noData
    case decodingError(String)
    case httpError(Int)
    case networkError(Error)
    case unauthorized
    case serverError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "无效的 URL"
        case .noData: return "没有数据"
        case .decodingError(let msg): return "数据解析错误：\(msg)"
        case .httpError(let code): return "HTTP 错误：\(code)"
        case .networkError(let error): return "网络错误：\(error.localizedDescription)"
        case .unauthorized: return "未授权，请重新登录"
        case .serverError(let msg): return "服务器错误：\(msg)"
        }
    }
}

// MARK: - API Response

struct APIResponse<T: Codable>: Codable {
    let code: Int
    let message: String
    let data: T
    let timestamp: Int
    
    var isSuccess: Bool { code == 200 }
}

// MARK: - Network Manager

class NetworkManager {
    static let shared = NetworkManager()
    private let session: URLSession
    
    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }
    
    // MARK: - GET Request
    
    func get<T: Codable>(
        endpoint: String,
        queryItems: [String: String]? = nil,
        responseType: T.Type
    ) async throws -> T {
        var components = URLComponents(string: APIConfig.baseURL + endpoint)
        components?.queryItems = [
            URLQueryItem(name: "access-token", value: APIConfig.accessToken)
        ]
        
        if let queryItems = queryItems {
            var items = components?.queryItems ?? []
            items.append(contentsOf: queryItems.map { URLQueryItem(name: $0.key, value: $0.value) })
            components?.queryItems = items
        }
        
        guard let url = components?.url else {
            throw NetworkError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(APIConfig.accessToken, forHTTPHeaderField: "x-api-key")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.noData
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.httpError(httpResponse.statusCode)
        }
        
        let apiResponse = try JSONDecoder().decode(APIResponse<T>.self, from: data)
        
        if !apiResponse.isSuccess {
            throw NetworkError.serverError(apiResponse.message)
        }
        
        return apiResponse.data
    }
    
    // MARK: - POST Request
    
    func post<T: Codable, B: Codable>(
        endpoint: String,
        body: B,
        responseType: T.Type
    ) async throws -> T {
        guard let url = URL(string: APIConfig.baseURL + endpoint) else {
            throw NetworkError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(APIConfig.accessToken, forHTTPHeaderField: "x-api-key")
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.noData
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.httpError(httpResponse.statusCode)
        }
        
        let apiResponse = try JSONDecoder().decode(APIResponse<T>.self, from: data)
        return apiResponse.data
    }
    
    // MARK: - PUT/PATCH Request
    
    func put<T: Codable, B: Codable>(
        endpoint: String,
        body: B,
        responseType: T.Type
    ) async throws -> T {
        guard let url = URL(string: APIConfig.baseURL + endpoint) else {
            throw NetworkError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(APIConfig.accessToken, forHTTPHeaderField: "x-api-key")
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.noData
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.httpError(httpResponse.statusCode)
        }
        
        let apiResponse = try JSONDecoder().decode(APIResponse<T>.self, from: data)
        return apiResponse.data
    }
    
    // MARK: - DELETE Request
    
    func delete<T: Codable>(
        endpoint: String,
        responseType: T.Type
    ) async throws -> T {
        guard let url = URL(string: APIConfig.baseURL + endpoint) else {
            throw NetworkError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue(APIConfig.accessToken, forHTTPHeaderField: "x-api-key")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.noData
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.httpError(httpResponse.statusCode)
        }
        
        let apiResponse = try JSONDecoder().decode(APIResponse<T>.self, from: data)
        return apiResponse.data
    }
}
