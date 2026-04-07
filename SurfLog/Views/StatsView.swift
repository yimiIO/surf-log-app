import SwiftUI

// MARK: - Stats View

struct StatsView: View {
    @StateObject private var viewModel = StatsViewModel()
    @State private var selectedRange: String = "month"
    
    let ranges = ["week", "month", "year", "all"]
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Level Card
                    if let stats = viewModel.stats {
                        LevelCard(level: stats.unlockedLevel)
                        
                        // Stats Grid
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            StatBigCard(
                                icon: "calendar",
                                value: "\(stats.sessions)",
                                label: "冲浪次数",
                                pct: stats.sessionsPct,
                                color: .blue
                            )
                            
                            StatBigCard(
                                icon: "clock",
                                value: String(format: "%.1f", stats.hours),
                                label: "总时长 (小时)",
                                pct: stats.hoursPct,
                                color: .green
                            )
                            
                            StatBigCard(
                                icon: "water.waves",
                                value: "\(stats.waves)",
                                label: "总浪数",
                                pct: stats.wavesPct,
                                color: .cyan
                            )
                            
                            StatBigCard(
                                icon: "map",
                                value: "\(stats.spots)",
                                label: "浪点数",
                                pct: nil,
                                color: .orange
                            )
                        }
                    } else {
                        ProgressView("加载统计中...")
                    }
                    
                    // Share Card Preview
                    if let shareCard = viewModel.shareCard {
                        ShareCardPreview(card: shareCard)
                    }
                }
                .padding()
            }
            .navigationTitle("统计")
            .toolbar {
                ToolbarItem(placement: .navigationBarBottom) {
                    Picker("范围", selection: $selectedRange) {
                        ForEach(ranges, id: \.self) { range in
                            Text(rangeLabel(for: range)).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedRange) { newValue in
                        Task {
                            await viewModel.loadStats(range: newValue)
                        }
                    }
                }
            }
            .refreshable {
                await viewModel.loadStats(range: selectedRange)
            }
        }
    }
    
    private func rangeLabel(for range: String) -> String {
        switch range {
        case "week": return "本周"
        case "month": return "本月"
        case "year": return "今年"
        case "all": return "全部"
        default: return range
        }
    }
}

// MARK: - Level Card

struct LevelCard: View {
    let level: String
    
    var body: some View {
        VStack(spacing: 12) {
            Text("当前等级")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Text(level)
                .font(.system(size: 60, weight: .bold, design: .rounded))
                .foregroundColor(.blue)
            
            Text("继续冲浪，解锁更高成就！")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(
            LinearGradient(
                colors: [Color.blue.opacity(0.1), Color.blue.opacity(0.05)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .cornerRadius(16)
    }
}

// MARK: - Stat Big Card

struct StatBigCard: View {
    let icon: String
    let value: String
    let label: String
    let pct: Double?
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                
                Spacer()
                
                if let pct = pct, pct != 0 {
                    HStack(spacing: 4) {
                        Image(systemName: pct >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.caption)
                        Text("\(Int(abs(pct)))%")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(pct >= 0 ? .green : .red)
                }
            }
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
            
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(color.opacity(0.05))
        .cornerRadius(12)
    }
}

// MARK: - Share Card Preview

struct ShareCardPreview: View {
    let card: ShareCard
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("分享卡片")
                .font(.headline)
            
            VStack(spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(card.milestone) 次")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("里程碑")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(card.level)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.blue)
                        Text("等级")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Divider()
                
                HStack(spacing: 24) {
                    VStack {
                        Text("\(card.totalSessions)")
                            .font(.headline)
                        Text("总次数")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    VStack {
                        Text("\(card.totalSpots)")
                            .font(.headline)
                        Text("浪点")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding()
            .background(Color.blue.opacity(0.05))
            .cornerRadius(12)
        }
    }
}

// MARK: - Stats ViewModel

@MainActor
class StatsViewModel: ObservableObject {
    @Published var stats: SurfStats?
    @Published var shareCard: ShareCard?
    @Published var isLoading = false
    
    func loadStats(range: String = "month") async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let (stats, shareCard) = try await (
                SurfLogService.shared.getStats(range: range),
                SurfLogService.shared.getShareCard(range: range)
            )
            self.stats = stats
            self.shareCard = shareCard
        } catch {
            print("加载统计失败：\(error)")
        }
    }
}

#Preview {
    StatsView()
}
