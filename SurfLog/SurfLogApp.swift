import SwiftUI

@main
struct SurfLogApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .onAppear {
                    appState.checkPermissions()
                }
        }
    }
}

// MARK: - App State

class AppState: ObservableObject {
    @Published var hasHealthKitAccess = false
    @Published var hasLocationAccess = false
    
    func checkPermissions() {
        // Check HealthKit
        HealthKitManager.shared.requestAuthorization { granted in
            DispatchQueue.main.async {
                self.hasHealthKitAccess = granted
            }
        }
        
        // Check Location
        LocationManager.shared.requestWhenInUseAuthorization()
    }
}

// MARK: - Content View

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            LogListView()
                .tabItem {
                    Label("日志", systemImage: "list.bullet")
                }
                .tag(0)
            
            StatsView()
                .tabItem {
                    Label("统计", systemImage: "chart.bar")
                }
                .tag(1)
            
            MapView()
                .tabItem {
                    Label("地图", systemImage: "map")
                }
                .tag(2)
            
            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "gear")
                }
                .tag(3)
        }
    }
}

// MARK: - Map View Placeholder

struct MapView: View {
    var body: some View {
        NavigationView {
            ZStack {
                Color.gray.opacity(0.1)
                    .ignoresSafeArea()
                
                VStack(spacing: 16) {
                    Image(systemName: "map")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    
                    Text("地图功能开发中")
                        .font(.headline)
                    
                    Text("即将支持冲浪地点标记和轨迹查看")
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("冲浪地图")
        }
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingAPIConfig = false
    
    var body: some View {
        NavigationView {
            Form {
                Section("账户") {
                    HStack {
                        Image(systemName: "person.circle")
                            .font(.title)
                            .foregroundColor(.blue)
                        VStack(alignment: .leading) {
                            Text("未登录")
                                .font(.headline)
                            Text("配置 API 密钥后即可使用")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section("权限状态") {
                    HStack {
                        Text("健康数据")
                        Spacer()
                        HStack {
                            Circle()
                                .fill(appState.hasHealthKitAccess ? Color.green : Color.red)
                                .frame(width: 8, height: 8)
                            Text(appState.hasHealthKitAccess ? "已授权" : "未授权")
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack {
                        Text("位置服务")
                        Spacer()
                        HStack {
                            Circle()
                                .fill(appState.hasLocationAccess ? Color.green : Color.red)
                                .frame(width: 8, height: 8)
                            Text(appState.hasLocationAccess ? "已授权" : "未授权")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section("开发") {
                    Button("API 配置") {
                        showingAPIConfig = true
                    }
                    
                    Button("清除缓存") {
                        // TODO: Clear cache
                    }
                    
                    Text("版本 1.0.0 (build 1)")
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("设置")
            .sheet(isPresented: $showingAPIConfig) {
                APIConfigView()
            }
        }
    }
}

// MARK: - API Config View

struct APIConfigView: View {
    @Environment(\.dismiss) var dismiss
    @AppStorage("api_base_url") private var apiBaseURL = "https://m.tinysurf.cc"
    @AppStorage("api_key") private var apiKey = ""
    @State private var testResult: String?
    @State private var isTesting = false
    
    var body: some View {
        NavigationView {
            Form {
                Section("API 配置") {
                    TextField("Base URL", text: $apiBaseURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                    
                    TextField("API Key", text: $apiKey)
                        .autocapitalization(.none)
                }
                
                Section("测试连接") {
                    Button(isTesting ? "测试中..." : "测试连接") {
                        Task {
                            await testConnection()
                        }
                    }
                    .disabled(isTesting)
                    
                    if let result = testResult {
                        Text(result)
                            .font(.caption)
                            .foregroundColor(result.hasPrefix("✅") ? .green : .red)
                    }
                }
            }
            .navigationTitle("API 配置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func testConnection() async {
        isTesting = true
        defer { isTesting = false }
        
        do {
            _ = try await SurfLogService.shared.getLogList()
            testResult = "✅ 连接成功"
        } catch {
            testResult = "❌ 连接失败：\(error.localizedDescription)"
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
