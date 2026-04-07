import SwiftUI

// MARK: - Log List View

struct LogListView: View {
    @StateObject private var viewModel = LogListViewModel()
    @State private var selectedRange: String = "month"
    @State private var showingCreateLog = false
    
    let ranges = ["week", "month", "year", "all"]
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading && viewModel.logs.isEmpty {
                    ProgressView("加载中...")
                } else if viewModel.logs.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        Text("还没有冲浪记录")
                            .font(.headline)
                        Text("开始你的第一次冲浪吧！")
                            .foregroundColor(.secondary)
                        Button("记录第一次冲浪") {
                            showingCreateLog = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        ForEach(viewModel.logs) { log in
                            LogRowView(log: log)
                                .onTapGesture {
                                    viewModel.selectedLog = log
                                }
                        }
                    }
                }
            }
            .navigationTitle("冲浪日志")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingCreateLog = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
                
                ToolbarItem(placement: .navigationBarBottom) {
                    Picker("范围", selection: $selectedRange) {
                        ForEach(ranges, id: \.self) { range in
                            Text(rangeLabel(for: range)).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedRange) { newValue in
                        Task {
                            await viewModel.loadLogs(range: newValue)
                        }
                    }
                }
            }
            .refreshable {
                await viewModel.loadLogs(range: selectedRange)
            }
            .sheet(isPresented: $showingCreateLog) {
                CreateLogView()
            }
            .navigationDestination(item: $viewModel.selectedLog) { log in
                LogDetailView(log: log)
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

// MARK: - Log Row View

struct LogRowView: View {
    let log: SurfingLog
    
    var body: some View {
        HStack(spacing: 12) {
            // Cover Image
            if let coverURL = log.cover, !coverURL.isEmpty {
                AsyncImage(url: URL(string: coverURL)) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.gray.opacity(0.3)
                }
                .frame(width: 60, height: 60)
                .cornerRadius(8)
            } else {
                Image(systemName: "water.waves")
                    .font(.system(size: 30))
                    .foregroundColor(.blue)
                    .frame(width: 60, height: 60)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(8)
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(log.spot_name)
                    .font(.headline)
                
                Text(log.displayDate)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 12) {
                    Label(log.displayDuration, systemImage: "clock")
                    Label(log.displayWaves, systemImage: "water.waves")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            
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
        .padding(.vertical, 4)
    }
}

// MARK: - Log List ViewModel

@MainActor
class LogListViewModel: ObservableObject {
    @Published var logs: [SurfingLog] = []
    @Published var isLoading = false
    @Published var selectedLog: SurfingLog?
    
    func loadLogs(range: String = "month") async {
        // Load from cache first
        if let cachedLogs = LocalStorageService.shared.loadLogs(range: range) {
            self.logs = cachedLogs
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let response = try await SurfLogService.shared.getLogList(range: range)
            self.logs = response.list
            
            // Save to cache
            LocalStorageService.shared.saveLogs(response.list, range: range)
        } catch {
            print("加载日志失败：\(error)")
        }
    }
}

#Preview {
    LogListView()
}
