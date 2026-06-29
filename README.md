# YOLO Flutter App - 实时目标检测

基于 [ultralytics_yolo](https://github.com/ultralytics/yolo-flutter-app) 插件构建的 Flutter 实时目标检测应用，支持多模型切换，所有模型离线内置，无需网络即可使用。

## 功能特性

- 实时摄像头目标检测（YOLO26 系列）
- 多模型切换：YOLOv11n (float32) + YOLO26 n/s/m/l/x (int8 量化)
- 全部模型预打包在 assets 中，完全离线可用
- 实时显示检测结果、置信度、FPS
- 支持暂停/继续检测、切换前后摄像头
- Material 3 深色主题，中文界面

## 内置模型

| 模型 | 格式 | 大小 | 说明 |
|------|------|------|------|
| YOLOv11n | float32 TFLite | 10.3 MB | 原始精度模型 |
| YOLO26n | int8 TFLite | 2.7 MB | 最快推理速度 |
| YOLO26s | int8 TFLite | 9.6 MB | 速度与精度平衡 |
| YOLO26m | int8 TFLite | 20.1 MB | 中等精度 |
| YOLO26l | int8 TFLite | 24.5 MB | 高精度 |
| YOLO26x | int8 TFLite | 54.2 MB | 最高精度 |

## 技术栈

- **Flutter** >= 3.32.1
- **ultralytics_yolo** (本地路径依赖)
- **TFLite** int8 量化模型，GPU 加速推理 (LiteRT)
- Android (CameraX) / iOS (AVFoundation)

## 快速开始

```bash
# 安装依赖
flutter pub get

# 运行到 Android 设备
flutter run -d <device-id>

# 构建 Release APK
flutter build apk --release
```

## 项目结构

```
yolo_app/
├── lib/
│   └── main.dart          # 主应用代码（检测界面 + 模型切换）
├── assets/
│   └── models/            # 全部 TFLite 模型文件
├── android/               # Android 原生配置
├── ios/                   # iOS 原生配置
└── pubspec.yaml           # 项目依赖与资源配置
```

## 界面预览

- 顶部：模型名称、检测目标数、实时 FPS
- 中部：摄像头实时画面 + 检测框叠加
- 底部：检测结果列表 + 控制按钮（模型切换/暂停/翻转摄像头）

## 许可证

遵循 Ultralytics AGPL-3.0 许可证
