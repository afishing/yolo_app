import 'package:flutter_test/flutter_test.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';

import 'package:yolo_app/main.dart';

void main() {
  testWidgets('App launches without error', (WidgetTester tester) async {
    await tester.pumpWidget(const YoloApp());
    // Verify the detection screen title is shown
    expect(find.text('YOLO 目标检测'), findsOneWidget);
  });

  testWidgets('shows only valid per-frame processing times', (tester) async {
    await tester.pumpWidget(const YoloApp());
    final view = tester.widget<YOLOView>(find.byType(YOLOView));
    final metrics = YOLOPerformanceMetrics(
      fps: 24,
      processingTimeMs: 16.25,
      frameNumber: 1,
      timestamp: DateTime.fromMillisecondsSinceEpoch(1234),
    );

    view.onPerformanceMetrics!(metrics);
    await tester.pump();
    expect(find.textContaining('FPS: 24.0'), findsOneWidget);
    expect(find.textContaining('处理: 16.3 ms'), findsOneWidget);

    for (final ms in [0.0, double.nan, double.infinity]) {
      view.onPerformanceMetrics!(metrics.copyWith(processingTimeMs: ms));
      await tester.pump();
      expect(find.textContaining('处理:'), findsNothing);
    }
  });

  testWidgets('opens and resets the performance snapshot', (tester) async {
    // The camera placeholder keeps animating without native hardware.
    // Advance the sheet transition without waiting for the camera to settle.
    Future<void> finishTransition() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
    }

    await tester.pumpWidget(const YoloApp());
    tester.widget<YOLOView>(find.byType(YOLOView)).onPerformanceMetrics!(
      YOLOPerformanceMetrics(
        fps: 24,
        processingTimeMs: 16,
        frameNumber: 1,
        timestamp: DateTime.fromMillisecondsSinceEpoch(1),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('模型性能对比'));
    await finishTransition();
    expect(find.textContaining('P95 16.0 ms'), findsOneWidget);
    await tester.tap(find.text('清空样本并重新统计'));
    await finishTransition();
    await tester.tap(find.byTooltip('模型性能对比'));
    await finishTransition();
    expect(find.textContaining('暂无样本'), findsOneWidget);
  });
}
