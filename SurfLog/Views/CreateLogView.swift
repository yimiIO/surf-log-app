import SwiftUI

// MARK: - Create Log View

struct CreateLogView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = CreateLogViewModel()
    @State private var showingSpotPicker = false
    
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
            }
            .navigationTitle("新建日志")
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
                    .disabled(!viewModel.canSave)
                }
            }
            .alert("请补全必填信息", isPresented: $viewModel.showError) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage)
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

// MARK: - Spot Picker

struct SpotPickerView: View {
    @Environment(\.dismiss) var dismiss
    let onSelect: (Spot) -> Void
    
    @State private var spots: [Spot] = [
        Spot(id: "19", name: "日月湾", latitude: 18.7, longitude: 110.3),
        Spot(id: "20", name: "石梅湾", latitude: 18.8, longitude: 110.2),
        Spot(id: "21", name: "清水湾", latitude: 18.4, longitude: 109.9),
    ]
    
    var body: some View {
        NavigationView {
            List(spots) { spot in
                Button {
                    onSelect(spot)
                    dismiss()
                } label: {
                    VStack(alignment: .leading) {
                        Text(spot.name)
                            .font(.headline)
                        Text("\(String(format: "%.2f", spot.latitude)), \(String(format: "%.2f", spot.longitude))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("选择浪点")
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
}

struct Spot: Identifiable {
    let id: String
    let name: String
    let latitude: Double
    let longitude: Double
}

// MARK: - Create Log ViewModel

@MainActor
class CreateLogViewModel: ObservableObject {
    // Basic Fields
    @Published var spotId: String = ""
    @Published var spotName: String = "选择浪点"
    @Published var spotLatitude: Double?
    @Published var spotLongitude: Double?
    @Published var date: Date = Date()
    @Published var duration: Int = 60
    @Published var waves: Int = 0
    
    // Optional Fields
    @Published var waveHeight: String = ""
    @Published var current: String = ""
    @Published var boardType: String = ""
    @Published var note: String = ""
    @Published var isPrivate: Bool = false
    
    // Watch Data
    @Published var watchData: WatchSurfData?
    
    // State
    @Published var isLoading = false
    @Published var showError = false
    @Published var errorMessage = ""
    @Published var isSuccess = false
    
    var canSave: Bool {
        !spotId.isEmpty && spotName != "选择浪点" && duration > 0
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
            
            let request = CreateLogRequest(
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
            
            _ = try await SurfLogService.shared.createLog(request: request)
            isSuccess = true
            
            // Post notification to refresh list
            NotificationCenter.default.post(name: .logCreated, object: nil)
            
        } catch {
            showError = true
            errorMessage = "保存失败：\(error.localizedDescription)"
        }
    }
}

extension Notification.Name {
    static let logCreated = Notification.Name("logCreated")
}

#Preview {
    CreateLogView()
}
