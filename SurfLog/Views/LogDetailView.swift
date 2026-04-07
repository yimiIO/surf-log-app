import SwiftUI

// MARK: - Log Detail View

struct LogDetailView: View {
    let log: SurfingLog
    @State private var showingEdit = false
    @State private var showingShare = false
    @State private var showingDeleteAlert = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Cover Image
                if let coverURL = log.cover, !coverURL.isEmpty {
                    AsyncImage(url: URL(string: coverURL)) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Color.gray.opacity(0.3)
                    }
                    .frame(height: 250)
                    .cornerRadius(12)
                }
                
                // Basic Info
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(log.spot_name)
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Spacer()
                        
                        if let level = log.level {
                            Text(level)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(4)
                        }
                    }
                    
                    if let spotSub = log.spot_sub {
                        Text(spotSub)
                            .foregroundColor(.secondary)
                    }
                    
                    Text(log.date)
                        .foregroundColor(.secondary)
                }
                
                Divider()
                
                // Stats Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    StatCard(icon: "clock", value: "\(log.duration)", unit: "分钟")
                    StatCard(icon: "water.waves", value: "\(log.waves)", unit: "浪")
                    if let waveHeight = log.wave_height {
                        StatCard(icon: "waveform.path.ecg", value: waveHeight, unit: "浪高")
                    }
                }
                
                // Watch Data (if available)
                if let watchData = log.watchData {
                    Divider()
                    
                    Text("运动数据")
                        .font(.headline)
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        if let topSpeed = watchData.top_speed_mps, topSpeed > 0 {
                            StatCard(icon: "gauge", value: String(format: "%.1f", topSpeed), unit: "m/s 最高速")
                        }
                        if let avgSpeed = watchData.avg_speed_mps, avgSpeed > 0 {
                            StatCard(icon: "gauge.badge.minus", value: String(format: "%.1f", avgSpeed), unit: "m/s 平均")
                        }
                        if let distance = watchData.total_wave_distance_m, distance > 0 {
                            StatCard(icon: "arrow.triangle.turn.up.right", value: String(format: "%.0f", distance), unit: "米 总距离")
                        }
                        if let calories = watchData.calories_burned_kcal, calories > 0 {
                            StatCard(icon: "flame", value: String(format: "%.0f", calories), unit: "千卡")
                        }
                        if let hrMax = watchData.heart_rate_max, hrMax > 0 {
                            StatCard(icon: "heart", value: "\(hrMax)", unit: "bpm 最大心率")
                        }
                        if let longestWave = watchData.longest_wave_m, longestWave > 0 {
                            StatCard(icon: "arrow.right", value: String(format: "%.0f", longestWave), unit: "米 最长浪")
                        }
                    }
                }
                
                // Note
                if let note = log.note, !note.isEmpty {
                    Divider()
                    
                    Text("备注")
                        .font(.headline)
                    
                    Text(note)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                // Media Gallery
                if let media = log.media, !media.isEmpty {
                    Divider()
                    
                    Text("照片")
                        .font(.headline)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(media) { item in
                                AsyncImage(url: URL(string: item.url)) { image in
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Color.gray.opacity(0.3)
                                }
                                .frame(width: 120, height: 120)
                                .cornerRadius(8)
                            }
                        }
                    }
                }
                
                Spacer(minLength: 40)
            }
            .padding()
        }
        .navigationTitle("日志详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        showingEdit = true
                    } label: {
                        Label("编辑", systemImage: "pencil")
                    }
                    
                    Button {
                        showingShare = true
                    } label: {
                        Label("分享", systemImage: "square.and.arrow.up")
                    }
                    
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
            }
        }
        .sheet(isPresented: $showingEdit) {
            EditLogView(log: log)
        }
        .alert("确定要删除这条日志吗？", isPresented: $showingDeleteAlert) {
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) {
                Task {
                    await deleteLog()
                }
            }
        }
    }
    
    private func deleteLog() async {
        do {
            _ = try await SurfLogService.shared.deleteLog(id: log.id)
            // 通知列表刷新
            NotificationCenter.default.post(name: .logDeleted, object: nil)
        } catch {
            print("删除失败：\(error)")
        }
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let icon: String
    let value: String
    let unit: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(unit)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.blue.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: - Extensions

extension SurfingLog {
    var watchData: WatchSurfData? {
        guard let _ = source_type else { return nil }
        return WatchSurfData(
            source_type: source_type ?? "",
            source_device: source_device ?? "",
            device_model: device_model ?? "",
            device_os_version: device_os_version ?? "",
            app_version: app_version ?? "",
            tracking_status: tracking_status ?? "",
            started_at: started_at ?? 0,
            ended_at: ended_at ?? 0,
            duration_sec: duration_sec ?? 0,
            timezone: timezone ?? "",
            water_time_sec: water_time_sec ?? 0,
            total_wave_distance_m: total_wave_distance_m ?? 0,
            total_wave_time_sec: total_wave_time_sec ?? 0,
            top_speed_mps: top_speed_mps ?? 0,
            avg_speed_mps: avg_speed_mps ?? 0,
            longest_wave_m: longest_wave_m ?? 0,
            best_wave_time_sec: best_wave_time_sec ?? 0,
            heart_rate_min: heart_rate_min ?? 0,
            heart_rate_avg: heart_rate_avg ?? 0,
            heart_rate_max: heart_rate_max ?? 0,
            calories_burned_kcal: calories_burned_kcal ?? 0,
            paddle_distance_m: paddle_distance_m ?? 0,
            paddle_time_sec: paddle_time_sec ?? 0,
            paddle_strokes: paddle_strokes ?? 0,
            tide_height_m: tide_height_m ?? 0,
            tide_stage: tide_stage ?? "",
            track_summary_json: track_summary_json ?? "{}",
            raw_payload_json: raw_payload_json ?? "{}"
        )
    }
}

extension Notification.Name {
    static let logDeleted = Notification.Name("logDeleted")
}

#Preview {
    NavigationView {
        LogDetailView(log: SurfingLog(
            id: 1,
            spot_id: "19",
            spot_name: "日月湾",
            date: "2026-04-07",
            duration: 90,
            waves: 12,
            spot_sub: "万宁/中国",
            wave_height: "1-2m",
            level: "G2",
            is_private: 0,
            status: 1
        ))
    }
}
