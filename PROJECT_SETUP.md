# SurfLog 项目设置指南

## 项目结构
```
surf-log-app/
├── SurfLog/                    # iOS 主应用
│   ├── Network/               # 网络层
│   ├── Models/                # 数据模型
│   ├── Services/              # 服务层
│   ├── Views/                 # UI 视图
│   ├── Info.plist
│   └── SurfLogApp.swift
├── SurfLogWatch Extension/    # Watch 扩展
│   ├── SurfLogWatchApp.swift
│   ├── ContentView.swift
│   ├── WatchSessionManager.swift
│   ├── Info.plist
│   └── Assets.xcassets/
└── README.md
```

## 在 Xcode 中创建项目

### 1. 创建 iOS App
1. 打开 Xcode，选择 "Create a new Xcode project"
2. 选择 "App" (iOS)
3. 配置：
   - Product Name: `SurfLog`
   - Team: 选择你的开发团队
   - Organization Identifier: 你的 bundle ID
   - Interface: `SwiftUI`
   - Language: `Swift`
4. 保存项目到 `surf-log-app/` 目录

### 2. 添加 Watch App
1. 在项目上右键，选择 "Add Target"
2. 选择 "watchOS" -> "App"
3. 配置：
   - Product Name: `SurfLogWatch`
   - Interface: `SwiftUI`
   - 取消勾选 "Include Notification Scene"
4. 保存

### 3. 添加源代码文件

#### iOS 主应用 (SurfLog)
将以下文件拖入 Xcode 项目的 SurfLog 组：

**Network/**
- `SurfLog/Network/APIClient.swift`

**Models/**
- `SurfLog/Models/SurfingLogModels.swift`

**Services/**
- `SurfLog/Services/SurfLogService.swift`
- `SurfLog/Services/LocalStorageService.swift`
- `SurfLog/Services/HealthKitManager.swift`
- `SurfLog/Services/LocationManager.swift`
- `SurfLog/Services/WatchConnectivityManager.swift`
- `SurfLog/Services/SurfDetectionAlgorithm.swift`

**Views/**
- `SurfLog/Views/LogListView.swift`
- `SurfLog/Views/LogDetailView.swift`
- `SurfLog/Views/CreateLogView.swift`
- `SurfLog/Views/EditLogView.swift`
- `SurfLog/Views/StatsView.swift`

**根目录**
- `SurfLog/SurfLogApp.swift` (替换默认的 App 文件)
- `SurfLog/Info.plist` (替换默认的 Info.plist)

#### Watch Extension (SurfLogWatch Extension)
将以下文件拖入 Xcode 项目的 SurfLogWatch Extension 组：

- `SurfLogWatch Extension/SurfLogWatchApp.swift`
- `SurfLogWatch Extension/ContentView.swift`
- `SurfLogWatch Extension/WatchSessionManager.swift`
- `SurfLogWatch Extension/Info.plist` (替换默认的 Info.plist)
- `SurfLogWatch Extension/Assets.xcassets/`

### 4. 配置 Capabilities

#### iOS Target
1. 选择 SurfLog target
2. 点击 "Signing & Capabilities"
3. 添加：
   - **HealthKit**: 勾选
   - **Location Updates**: 勾选
   - **Background Modes**: 勾选 "Background fetch"

#### Watch Target
1. 选择 SurfLogWatch Extension target
2. 点击 "Signing & Capabilities"
3. 添加：
   - **HealthKit**: 勾选
   - **Location Updates**: 勾选

### 5. 配置 Info.plist

#### iOS Info.plist
确保包含以下权限描述：
- `NSHealthShareUsageDescription`: "我们需要访问您的健康数据来追踪冲浪 session"
- `NSHealthUpdateUsageDescription`: "我们需要记录您的运动数据"
- `NSLocationWhenInUseUsageDescription`: "我们需要记录您的冲浪位置"
- `NSLocationAlwaysUsageDescription`: "我们需要在后台记录您的冲浪轨迹"

#### Watch Info.plist
确保包含：
- `WKCompanionAppBundleIdentifier`: 指向 iOS 应用的 bundle ID
- `NSHealthShareUsageDescription`
- `NSHealthUpdateUsageDescription`

### 6. 构建和运行

1. 选择 iOS 模拟器或真机
2. Cmd+B 构建
3. Cmd+R 运行

## 测试流程

### 1. 权限授权
- 首次启动时授权 HealthKit 和 Location
- 在 Watch 上授权相应权限

### 2. 配置 API
- 进入设置 -> API 配置
- 输入 API Key

### 3. 测试 Watch 到 iPhone 同步
1. 在 Watch 上点击 "开始冲浪"
2. 等待 GPS 和心率数据收集
3. 点击 "结束冲浪"
4. 检查 iPhone 是否收到数据
5. 验证 API 上传是否成功

## 常见问题

### Watch Connectivity 不工作
- 确保 iPhone 和 Watch 都运行应用
- 检查蓝牙和 WiFi 连接
- 重启两个设备的应用

### HealthKit 数据无法读取
- 检查权限设置：设置 -> 隐私 -> 健康
- 确保在 iPhone 的 Health 应用中授权了 SurfLog

### 位置数据不准确
- 确保开启高精度定位
- 在户外测试，避免室内 GPS 漂移
