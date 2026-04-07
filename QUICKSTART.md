# SurfLog 快速启动指南

## 📋 当前状态

✅ **已完成组件**:
- iOS 网络层 (APIClient.swift)
- iOS 数据模型 (SurfingLogModels.swift)
- iOS 服务层 (SurfLogService, LocalStorageService)
- HealthKit 管理器 (HealthKitManager.swift)
- 位置服务管理器 (LocationManager.swift)
- Watch 连接管理器 (WatchConnectivityManager.swift)
- 冲浪检测算法 (SurfDetectionAlgorithm.swift)
- iOS 主界面 (LogList, LogDetail, CreateLog, EditLog, Stats)
- Watch 应用入口 (SurfLogWatchApp.swift)
- Watch 会话管理 (WatchSessionManager.swift)
- Watch 用户界面 (ContentView.swift + 子视图)

⚠️ **待完成**:
- Xcode 项目配置 (需手动创建)
- Watch 到 iPhone 数据同步集成
- 端到端测试

## 🚀 5 分钟快速启动

### 步骤 1: 创建 Xcode 项目 (2 分钟)

```bash
# 打开 Xcode
open -a Xcode

# 1. File -> New -> Project
# 2. 选择 iOS -> App
# 3. 填写:
#    - Product Name: SurfLog
#    - Interface: SwiftUI
#    - Language: Swift
# 4. 保存到 surf-log-app/ 目录
```

### 步骤 2: 添加 Watch 扩展 (1 分钟)

```
# 在 Xcode 中:
# 1. File -> New -> Target
# 2. 选择 watchOS -> App
# 3. Product Name: SurfLogWatch
# 4. 取消勾选 "Include Notification Scene"
```

### 步骤 3: 导入源代码 (2 分钟)

```bash
# 在 Finder 中打开项目目录
open /root/.openclaw/deer-flow/backend/.deer-flow/threads/9921309a-cfc2-496b-9da6-f8bb5cdcb3db/user-data/workspace/surf-log-app

# 在 Xcode 中:
# 1. 右键 SurfLog 组 -> Add Files to "SurfLog"
# 2. 选择 SurfLog/ 下的所有 .swift 文件
# 3. 确保勾选 "Copy items if needed"
# 4. 对 SurfLogWatch Extension 重复此操作
```

### 步骤 4: 配置权限 (1 分钟)

在 Xcode 中配置 Capabilities:

**iOS Target:**
- HealthKit ✓
- Location Updates ✓
- Background Modes -> Background fetch ✓

**Watch Target:**
- HealthKit ✓

### 步骤 5: 构建运行

```
Cmd + B  # 构建
Cmd + R  # 运行
```

## 📱 测试流程

### 首次启动
1. 授权 HealthKit 权限
2. 授权 Location 权限
3. 进入设置 -> API 配置
4. 输入 API Key 测试连接

### Watch 测试
1. 在 Watch 上打开 SurfLog
2. 点击 "开始冲浪"
3. 等待 GPS 定位 (约 10 秒)
4. 模拟冲浪动作 (可选)
5. 点击 "结束冲浪"
6. 检查 iPhone 是否收到数据

## 🔧 故障排查

### 问题：Watch 无法连接 iPhone
**解决**:
- 确保两个设备都运行了应用
- 检查蓝牙/WiFi 连接
- 重启应用

### 问题：HealthKit 无数据
**解决**:
- 设置 -> 隐私 -> 健康 -> SurfLog -> 开启所有权限
- 在 iPhone 健康应用中授权

### 问题：GPS 数据不准确
**解决**:
- 在户外测试
- 等待 GPS 信号稳定 (10-30 秒)
- 开启高精度定位

## 📞 下一步

1. **本周**: 完成 Xcode 项目配置
2. **本周**: 在真机上测试基础功能
3. **下周**: 优化冲浪检测算法
4. **下周**: 添加数据可视化

## 📚 文档索引

- `README.md` - 项目概述
- `PROJECT_SETUP.md` - 详细设置指南
- `QUICKSTART.md` - 本文件 (快速启动)

## 🎯 核心功能清单

- [x] 网络层和 API 集成
- [x] 数据模型和本地存储
- [x] HealthKit 集成
- [x] GPS 位置追踪
- [x] Watch Connectivity
- [x] 冲浪检测算法
- [x] iOS 主界面
- [x] Watch 界面
- [ ] 端到端同步测试
- [ ] 性能优化
- [ ] App Store 发布准备
