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
}
