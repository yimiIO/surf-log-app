import SwiftUI

// MARK: - Edit Log View

struct EditLogView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel: EditLogViewModel
    @State private var showingSpotPicker = false
    
    init(log: SurfingLog) {
        _viewModel = StateObject(wrappedValue: EditLogViewModel(log: log))
    }
    
    var body: some View {
        NavigationView {
            Form {
                // Basic Info Section
                Section("基础信息") {
                    // Spot Picker
                    Button {
                        showingSpotPicker = true
                    } label: {
                        HStack {
                            Text("浪点")
                            Spacer()
                            Text(viewModel.spotName)
                                .foregroundColor(.secondary)
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    // Date Picker
                    DatePicker(
                        "日期",
                        selection: $viewModel.date,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                    
                    // Duration
                    HStack {
                        Text("时长")
                        Spacer()
                        Stepper("\(viewModel.duration) 分钟", value: $viewModel.duration, in: 15...300, step: 15)
                    }
                    
                    // Waves Count
                    HStack {
                        Text("浪数")
                        Spacer()
                        Stepper("\(viewModel.waves)", value: $viewModel.waves, in: 0...100)
                    }
                }
                
                // Optional Info Section
                Section("可选信息") {
                    // Wave Height
                    TextField("浪高 (如：1-2m)", text: $viewModel.waveHeight)
                    
                    // Current Condition
                    TextField("海况 (如：clean)", text: $viewModel.current)
                    
                    // Board Type
                    TextField("板型 (如：longboard)", text: $viewModel.boardType)
                    
                    // Note
                    TextEditor(text: $viewModel.note)
                        .frame(minHeight: 80)
                    
                    // Privacy Toggle
                    Toggle("私密日志", isOn: $viewModel.isPrivate)
                }
                
                // Watch Data Section (if available)
                if let watchData = viewModel.watchData {
                    Section("手表记录数据") {
                        LabeledContent("最高速度", value: String(format: "%.2f m/s", watchData.top_speed_mps))
                        LabeledContent("平均速度", value: String(format: "%.2f m/s", watchData.avg_speed_mps))
                        LabeledContent("总距离", value: String(format: "%.0f m", watchData.total_wave_distance_m))
                        LabeledContent("卡路里", value: String(format: "%.0f kcal", watchData.calories_burned_kcal))
                        LabeledContent("最大心率", value: "\(watchData.heart_rate_max) bpm")
                        LabeledContent("最长浪", value: String(format: "%.0f m", watchData.longest_wave_m))
                    }
                }
                
                // Danger Zone
                Section {
                    Button(role: .destructive) {
                        Task {
                            await viewModel.deleteLog()
                            if viewModel.isDeleted {
                                dismiss()
                            }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Label("删除日志", systemImage: "trash")
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("编辑日志")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        Task {
                            await viewModel.saveLog()
                            if viewModel.isSuccess {
                                dismiss()
                            }
                        }
                    }
                    .disabled(!viewModel.canSave || !viewModel.hasChanges)
                }
            }
            .alert("请补全必填信息", isPresented: $viewModel.showError) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage)
            }
            .alert("确定要删除吗？", isPresented: $viewModel.showDeleteConfirm) {
                Button("取消", role: .cancel) {}
                Button("删除", role: .destructive) {
                    Task {
                        await viewModel.deleteLog()
                    }
                }
            } message: {
                Text("此操作无法撤销")
            }
            .sheet(isPresented: $showingSpotPicker) {
                SpotPickerView { spot in
                    viewModel.spotId = spot.id
                    viewModel.spotName = spot.name
                    viewModel.spotLatitude = spot.latitude
                    viewModel.spotLongitude = spot.longitude
                }
            }
        }
    }
}

// MARK: - Edit Log ViewModel

@MainActor
class EditLogViewModel: ObservableObject {
    // Original Log
    private let originalLog: SurfingLog
    
    // Basic Fields
    @Published var spotId: String
    @Published var spotName: String
    @Published var spotLatitude: Double?
    @Published var spotLongitude: Double?
    @Published var date: Date
    @Published var duration: Int
    @Published var waves: Int
    
    // Optional Fields
    @Published var waveHeight: String
    @Published var current: String
    @Published var boardType: String
    @Published var note: String
    @Published var isPrivate: Bool
    
    // Watch Data
    @Published var watchData: WatchSurfData?
    
    // State
    @Published var isLoading = false
    @Published var showError = false
    @Published var errorMessage = ""
    @Published var showDeleteConfirm = false
    @Published var isSuccess = false
    @Published var isDeleted = false
    
    var canSave: Bool {
        !spotId.isEmpty && spotName != "选择浪点" && duration > 0
    }
    
    var hasChanges: Bool {
        spotId != originalLog.spot_id ||
        duration != originalLog.duration ||
        waves != originalLog.waves ||
        waveHeight != originalLog.wave_height ?? "" ||
        current != originalLog.current ?? "" ||
        boardType != originalLog.board_type ?? "" ||
        note != originalLog.note ?? "" ||
        isPrivate != (originalLog.is_private == 1)
    }
    
    init(log: SurfingLog) {
        self.originalLog = log
        
        self.spotId = log.spot_id
        self.spotName = log.spot_name
        self.spotLatitude = log.spot_latitude
        self.spotLongitude = log.spot_longitude
        
        // Parse date
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        self.date = dateFormatter.date(from: log.date) ?? Date()
        
        self.duration = log.duration
        self.waves = log.waves
        self.waveHeight = log.wave_height ?? ""
        self.current = log.current ?? ""
        self.boardType = log.board_type ?? ""
        self.note = log.note ?? ""
        self.isPrivate = log.is_private == 1
        
        self.watchData = log.watchData
    }
    
    func saveLog() async {
        guard canSave else {
            showError = true
            errorMessage = "请填写必填项：浪点、日期、时长"
            return
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd"
            let dateString = dateFormatter.string(from: date)
            
            let request = UpdateLogRequest(
                id: originalLog.id,
                spot_id: spotId,
                spot_name: spotName,
                date: dateString,
                duration: duration,
                waves: waves,
                spot_sub: nil,
                spot_latitude: spotLatitude,
                spot_longitude: spotLongitude,
                wave_height: waveHeight.isEmpty ? nil : waveHeight,
                current: current.isEmpty ? nil : current,
                board_type: boardType.isEmpty ? nil : boardType,
                note: note.isEmpty ? nil : note,
                media: nil,
                level: nil,
                cover: nil,
                is_private: isPrivate ? 1 : 0,
                watchData: watchData
            )
            
            _ = try await SurfLogService.shared.updateLog(request: request)
            isSuccess = true
            
            // Post notification to refresh list
            NotificationCenter.default.post(name: .logUpdated, object: nil)
            
        } catch {
            showError = true
            errorMessage = "保存失败：\(error.localizedDescription)"
        }
    }
    
    func deleteLog() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await SurfLogService.shared.deleteLog(id: originalLog.id)
            isDeleted = true
            
            // Post notification to refresh list
            NotificationCenter.default.post(name: .logDeleted, object: nil)
            
        } catch {
            showError = true
            errorMessage = "删除失败：\(error.localizedDescription)"
        }
    }
}

extension Notification.Name {
    static let logUpdated = Notification.Name("logUpdated")
    static let logDeleted = Notification.Name("logDeleted")
}

#Preview {
    // Preview with sample data
    let sampleLog = SurfingLog(
        id: 1,
        spot_id: "19",
        spot_name: "日月湾",
        date: "2024-01-15",
        duration: 90,
        waves: 12,
        spot_sub: nil,
        spot_latitude: 18.7,
        spot_longitude: 110.3,
        wave_height: "1-2m",
        current: "clean",
        board_type: "shortboard",
        note: "很棒的一天",
        media: [],
        level: "A",
        cover: nil,
        is_private: 0,
        watchData: nil
    )
    return EditLogView(log: sampleLog)
}
