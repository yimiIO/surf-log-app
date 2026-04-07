# SurfLog - 冲浪记录应用

原生 Apple Watch + iOS 冲浪日志应用，自动追踪冲浪 session。

## 快速开始

- 🚀 [QUICKSTART.md](QUICKSTART.md) - 5 分钟快速启动指南
- 📖 [PROJECT_SETUP.md](PROJECT_SETUP.md) - 详细项目配置说明

## 功能特性

- ✅ 自动冲浪检测 (Watch GPS + 心率 + 运动传感器)
- ✅ HealthKit 数据集成
- ✅ 位置追踪和地理编码
- ✅ Watch 到 iPhone 自动同步
- ✅ API 上传和本地缓存
- ✅ 冲浪统计和数据分析

## 项目结构

```
SurfLog/
├── Network/           # API 客户端
├── Models/            # 数据模型
├── Views/             # SwiftUI 界面
├── ViewModels/        # 视图模型
├── Services/          # 业务服务（HealthKit、CoreLocation）
└── Utils/             # 工具类

SurfLogWatch Extension/
├── Sensors/           # 传感器数据采集
├── Detection/         # 冲浪检测算法
└── Sync/              # 数据同步
```

## 技术栈

- **iOS**: SwiftUI + Combine
- **watchOS**: WatchKit + HealthKit + CoreLocation
- **通信**: WatchConnectivity
- **本地存储**: UserDefaults (轻量级)
- **网络**: URLSession + Codable
- **架构**: MVVM + Service Layer

## API 配置

基础 URL: `/api/tiny-subscribe/v1/member/surfing-log`

认证方式:
- Header: `x-api-key: <access_token>`
- 或 Query: `?access-token=<access_token>`
