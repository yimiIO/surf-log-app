import SwiftUI

struct ContentView: View {
    @EnvironmentObject var sessionManager: WatchSessionManager
    @State private var showingPermissions = false
    
    var body: some View {
        VStack(spacing: 20) {
            // 状态显示
            StatusView()
            
            Divider()
            
            // 控制按钮
            if sessionManager.isSessionActive {
                EndSessionButton()
            } else {
                StartSessionButton()
            }
            
            // 实时数据
            if sessionManager.isSessionActive {
                LiveStatsView()
            }
            
            Spacer()
            
            // 权限按钮
            Button(action: { showingPermissions = true }) {
                Image(systemName: "gearshape")
                    .font(.system(size: 20))
            }
            .sheet(isPresented: $showingPermissions) {
                PermissionsView()
            }
        }
        .padding()
        .onAppear {
            Task {
                await sessionManager.requestAllPermissions()
            }
        }
    }
}

// MARK: - 状态视图

struct StatusView: View {
    @EnvironmentObject var sessionManager: WatchSessionManager
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: sessionManager.isSessionActive ? "waveform" : "water.waves")
                .font(.system(size: 40))
                .foregroundColor(sessionManager.isSessionActive ? .green : .blue)
            
            Text(sessionManager.sessionMessage)
                .font(.system(size: 14, weight: .medium))
                .multilineTextAlignment(.center)
            
            if sessionManager.isSessionActive {
                Text(formatDuration(sessionManager.currentSessionDuration))
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .foregroundColor(.primary)
            }
        }
    }
    
    private func formatDuration(_ seconds: Int64) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}

// MARK: - 开始按钮

struct StartSessionButton: View {
    @EnvironmentObject var sessionManager: WatchSessionManager
    
    var body: some View {
        Button(action: {
            sessionManager.startSession()
        }) {
            HStack {
                Image(systemName: "play.fill")
                Text("开始冲浪")
            }
            .font(.system(size: 18, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.green)
            .cornerRadius(12)
        }
    }
}

// MARK: - 结束按钮

struct EndSessionButton: View {
    @EnvironmentObject var sessionManager: WatchSessionManager
    
    var body: some View {
        Button(action: {
            Task {
                await sessionManager.endSession()
            }
        }) {
            HStack {
                Image(systemName: "stop.fill")
                Text("结束")
            }
            .font(.system(size: 18, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.red)
            .cornerRadius(12)
        }
    }
}

// MARK: - 实时统计视图

struct LiveStatsView: View {
    @EnvironmentObject var sessionManager: WatchSessionManager
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                StatBox(title: "心率", value: "\(sessionManager.currentHeartRate)", unit: "bpm", icon: "heart.fill")
                StatBox(title: "速度", value: String(format: "%.1f", sessionManager.currentSpeed), unit: "m/s", icon: "gauge")
            }
            
            HStack {
                StatBox(title: "时长", value: formatDuration(sessionManager.currentSessionDuration), unit: "", icon: "clock")
                StatBox(title: "浪数", value: "\(sessionManager.currentWaveCount)", unit: "", icon: "waveform.path")
            }
        }
    }
    
    private func formatDuration(_ seconds: Int64) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}

struct StatBox: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 12))
                Text(title)
                    .font(.system(size: 10))
            }
            .foregroundColor(.secondary)
            
            HStack(spacing: 2) {
                Text(value)
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 10))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.gray.opacity(0.2))
        .cornerRadius(8)
    }
}

// MARK: - 权限视图

struct PermissionsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var healthKitGranted = false
    @State private var locationGranted = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("所需权限")) {
                    HStack {
                        Image(systemName: "heart")
                        VStack(alignment: .leading) {
                            Text("健康数据")
                            Text("访问心率数据")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: healthKitGranted ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(healthKitGranted ? .green : .gray)
                    }
                    
                    HStack {
                        Image(systemName: "location")
                        VStack(alignment: .leading) {
                            Text("位置信息")
                            Text("记录冲浪轨迹")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: locationGranted ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(locationGranted ? .green : .gray)
                    }
                }
                
                Section {
                    Text("这些权限用于自动检测您的冲浪活动并记录相关数据。")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("权限设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(WatchSessionManager.shared)
}
