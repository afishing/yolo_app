import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:ultralytics_yolo/core/yolo_model_manager.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';

import 'frame_history.dart';
import 'model_selection.dart';

void main() {
  runApp(const YoloApp());
}

class YoloApp extends StatelessWidget {
  const YoloApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YOLO Object Detection',
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
      ),
      home: const DetectionScreen(),
    );
  }
}

/// 模型选项数据
class ModelOption {
  final String id;
  final String displayName;
  final bool isLocal;

  const ModelOption({
    required this.id,
    required this.displayName,
    this.isLocal = false,
  });
}

/// 实时摄像头目标检测界面（支持多模型切换 + 在线下载）
class DetectionScreen extends StatefulWidget {
  const DetectionScreen({super.key});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
  final YOLOViewController _controller = YOLOViewController();

  // 默认使用本地模型（无需网络即可启动）
  final _model = ModelSelection('assets/models/yolo11n.tflite');
  YOLOTask _currentTask = YOLOTask.detect;

  bool _isDetecting = true;
  int _detectionCount = 0;
  double _fps = 0.0;
  double? _processingMs;
  final _history = FrameHistory();
  final List<YOLOResult> _latestResults = [];

  // 模型加载/下载状态
  bool get _isModelLoading => _model.loading;
  String? _modelErrorMessage;
  double? _downloadProgress; // null = 未在下载, 0.0~1.0 = 下载中
  String? _downloadingModelId;

  StreamSubscription<DownloadProgress>? _progressSub;

  // 当前仓库内置了 Android 的 TFLite 模型。
  late final List<ModelOption> _modelOptions = [
    const ModelOption(
      id: 'assets/models/yolo11n.tflite',
      displayName: 'YOLOv11n (float32)',
      isLocal: true,
    ),
    ...YOLO.officialModels(task: YOLOTask.detect).map(
      (id) => ModelOption(
        id: id,
        displayName: '${id.replaceFirst('yolo', 'YOLO')} (int8)',
        isLocal: defaultTargetPlatform == TargetPlatform.android,
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    // 监听模型下载进度
    _progressSub = YOLOModelManager.downloadProgress.listen((progress) {
      if (!mounted || !_isModelLoading) return;
      if (progress.modelId == _downloadingModelId) {
        setState(() {
          _downloadProgress = progress.fraction;
          if (progress.fraction >= 1.0) {
            _downloadProgress = null;
            _downloadingModelId = null;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _progressSub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onResult(List<YOLOResult> results) {
    if (!mounted || _isModelLoading || !_isDetecting) return;
    setState(() {
      _latestResults
        ..clear()
        ..addAll(results);
      _detectionCount = results.length;
    });
  }

  void _onPerformanceMetrics(YOLOPerformanceMetrics metrics) {
    if (!mounted || _isModelLoading || !_isDetecting) return;
    setState(() {
      _fps = metrics.fps;
      final ms = metrics.processingTimeMs;
      _history.add(_model.active, metrics.fps, ms);
      _processingMs = ms.isFinite && ms > 0 ? ms : null;
    });
  }

  void _onModelLoad(String modelPath, YOLOTask? task) {
    if (!mounted || !_model.complete(modelPath, success: true)) return;
    setState(() {
      _downloadProgress = null;
      _downloadingModelId = null;
      if (task != null) _currentTask = task;
    });
  }

  void _onModelError(Object error, String modelPath, YOLOTask? task) {
    if (!mounted || !_model.complete(modelPath, success: false)) return;
    setState(() {
      _modelErrorMessage = '模型加载失败: $error';
      _downloadProgress = null;
      _downloadingModelId = null;
    });
  }

  Future<void> _switchModel() async {
    if (!mounted || _isModelLoading) return;

    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) {
        return ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '选择检测模型',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            ..._modelOptions.map((option) {
              final isSelected = option.id == _model.active;
              return ListTile(
                leading: Icon(
                  isSelected
                      ? Icons.check_circle
                      : option.isLocal
                          ? Icons.cloud_off
                          : Icons.cloud_download,
                  color: isSelected
                      ? Colors.teal
                      : option.isLocal
                          ? Colors.orange
                          : Colors.blue,
                ),
                title: Text(option.displayName),
                subtitle: Text(
                  option.isLocal
                      ? '已内置，无需网络'
                      : '需在线下载（首次使用）',
                  style: TextStyle(
                    fontSize: 12,
                    color: option.isLocal ? Colors.teal : Colors.blue,
                  ),
                ),
                trailing: isSelected
                    ? const Text('当前',
                        style: TextStyle(color: Colors.teal, fontSize: 12))
                    : null,
                onTap: () => Navigator.pop(ctx, option.id),
              );
            }),
          ],
        );
      },
    );

    if (!mounted || selected == null || !_model.request(selected)) return;
    // YOLOView 根据 modelPath 变化切换模型。手动再调用一次会重复加载。
    setState(() {
      _modelErrorMessage = null;
      _downloadProgress = null;
      _downloadingModelId = selected.startsWith('assets/') ? null : selected;
      _latestResults.clear();
      _detectionCount = 0;
      _fps = 0;
      _processingMs = null;
    });
  }

  void _toggleDetection() {
    if (_isDetecting) {
      _controller.pause();
    } else {
      _controller.resume();
    }
    setState(() => _isDetecting = !_isDetecting);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // YOLO 实时摄像头视图
          Positioned.fill(
            child: YOLOView(
              modelPath: _model.target,
              task: _currentTask,
              controller: _controller,
              onResult: _onResult,
              onPerformanceMetrics: _onPerformanceMetrics,
              onModelLoad: _onModelLoad,
              onModelError: _onModelError,
            ),
          ),

          // 暂停遮罩
          if (!_isDetecting && !_isModelLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: const Center(
                  child: Text(
                    '检测已暂停',
                    style: TextStyle(color: Colors.white70, fontSize: 20),
                  ),
                ),
              ),
            ),

          // 模型加载/下载遮罩
          if (_isModelLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.7),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_downloadProgress != null) ...[
                        // 下载进度
                        SizedBox(
                          width: 200,
                          child: LinearProgressIndicator(
                            value: _downloadProgress,
                            backgroundColor: Colors.white24,
                            valueColor:
                                const AlwaysStoppedAnimation(Colors.teal),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '下载模型中... ${(_downloadProgress! * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _model.target,
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 12),
                        ),
                      ] else ...[
                        // 加载中
                        const CircularProgressIndicator(
                          color: Colors.teal,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          '加载模型中...',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

          // 错误提示
          if (_modelErrorMessage != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.white),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _modelErrorMessage!,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _modelErrorMessage = null),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 20),
                    ),
                  ],
                ),
              ),
            ),

          // 顶部信息栏
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 8,
                left: 16,
                right: 16,
                bottom: 8,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.videocam, color: Colors.teal),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'YOLO 目标检测',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          '模型: ${_getModelDisplayName()} | 检测到: $_detectionCount 个目标 | FPS: ${_fps.toStringAsFixed(1)}'
                          '${_processingMs == null ? '' : ' | 处理: ${_processingMs!.toStringAsFixed(1)} ms'}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '模型性能对比',
                    icon: const Icon(Icons.insights, color: Colors.tealAccent),
                    onPressed: _showPerformance,
                  ),
                ],
              ),
            ),
          ),

          // 底部检测结果列表
          if (_latestResults.isNotEmpty && _isDetecting && !_isModelLoading)
            Positioned(
              bottom: 120,
              left: 16,
              right: 16,
              child: Container(
                constraints: const BoxConstraints(maxHeight: 150),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(8),
                  itemCount: _latestResults.length > 5
                      ? 5
                      : _latestResults.length,
                  itemBuilder: (context, index) {
                    final r = _latestResults[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.teal,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            r.className,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${(r.confidence * 100).toStringAsFixed(1)}%',
                            style: const TextStyle(color: Colors.teal),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

          // 底部控制栏
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom + 16,
                top: 16,
                left: 16,
                right: 16,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // 切换模型按钮
                  _buildControlButton(
                    icon: Icons.model_training,
                    label: '模型',
                    onTap: _switchModel,
                  ),
                  // 暂停/继续检测
                  _buildControlButton(
                    icon: _isDetecting ? Icons.pause : Icons.play_arrow,
                    label: _isDetecting ? '暂停' : '继续',
                    onTap: _toggleDetection,
                    isActive: _isDetecting,
                  ),
                  // 切换摄像头
                  _buildControlButton(
                    icon: Icons.cameraswitch,
                    label: '翻转',
                    onTap: () => _controller.switchCamera(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPerformance() {
    final rows = _history.snapshot();
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text('模型性能对比', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('打开时的快照 · 每个模型最近 120 个有效样本。P95 是 95% 样本未超过的处理耗时。'),
            if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('暂无样本。启动检测并切换模型后，可在这里对比。'),
              ),
            for (final row in rows)
              Card(
                child: ListTile(
                  title: Text(_displayName(row.model)),
                  subtitle: Text(
                    '${row.samples} 个样本 · 平均 ${row.averageFps.toStringAsFixed(1)} FPS\n'
                    '中位 ${row.medianMs.toStringAsFixed(1)} ms · P95 ${row.p95Ms.toStringAsFixed(1)} ms',
                  ),
                ),
              ),
            if (rows.isNotEmpty)
              TextButton.icon(
                onPressed: () {
                  _history.clear();
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.refresh),
                label: const Text('清空样本并重新统计'),
              ),
          ],
        ),
      ),
    );
  }

  String _getModelDisplayName() => _displayName(_model.active);

  String _displayName(String id) {
    final option = _modelOptions.where((o) => o.id == id).firstOrNull;
    return option?.displayName ?? id;
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.teal.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive ? Colors.teal : Colors.white24,
                width: 2,
              ),
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.teal : Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.teal : Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
