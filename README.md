# YOLO Flutter App - 实时目标检测

基于 [ultralytics_yolo](https://github.com/ultralytics/yolo-flutter-app) 插件构建的 Flutter 实时目标检测应用，支持多模型切换。Android 检测模型已随应用打包，无需联网下载。

## 功能特性

- 实时摄像头目标检测（YOLO26 系列）
- 在 YOLOv11n (float32) 和 YOLO26 n/s/m/l/x (int8 量化) 之间切换。加载失败时保留上一个可用模型，可以重新选择。
- Android 直接使用 assets 中的 TFLite 模型。iOS 需要单独配置兼容的 Core ML 模型。
- 实时显示检测结果、置信度、FPS 和每帧处理耗时（插件提供有效数据时显示）
- 支持暂停/继续检测、切换前后摄像头
- Material 3 深色主题，中文界面

## 模型性能对比

在相同场景下依次选择两个模型，等各自的帧率稳定后，点右上角的折线图图标。面板展示打开时的快照，分别统计每个模型最近 120 个有效样本的平均 FPS、处理耗时中位数和 P95。P95 能帮助识别偶发的慢帧。切换场景时点「清空样本并重新统计」。样本只在当前检测界面的内存里保存，不记录画面。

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
- **ultralytics_yolo**（pub.dev 依赖，当前锁定 0.6.5）
- **TFLite** int8 量化模型，GPU 加速推理 (LiteRT)
- Android (CameraX) / iOS (AVFoundation)

## 快速开始

```bash
# 安装依赖
flutter pub get

# 验证模型切换状态（不需要相机）
flutter test test/model_selection_test.dart

# 运行到 Android 设备
flutter run -d <device-id>

# 构建 Release APK
flutter build apk --release
```

## 项目结构

```
yolo_app/
├── lib/
│   ├── model_selection.dart # 模型切换、回退和重试
│   └── main.dart          # 主应用代码（检测界面 + 模型切换）
├── assets/
│   └── models/            # 全部 TFLite 模型文件
├── android/               # Android 原生配置
├── ios/                   # iOS 原生配置
└── pubspec.yaml           # 项目依赖与资源配置
```

## 界面预览

- 顶部显示模型名称、检测目标数、实时 FPS 和每帧处理耗时。耗时以毫秒计，不含摄像头采集、界面绘制或网络延迟。
- 中部：摄像头实时画面 + 检测框叠加
- 底部：检测结果列表 + 控制按钮（模型切换/暂停/翻转摄像头）

## 许可证

遵循 Ultralytics AGPL-3.0 许可证
