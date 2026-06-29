import 'package:flutter_test/flutter_test.dart';

import 'package:yolo_app/main.dart';

void main() {
  testWidgets('App launches without error', (WidgetTester tester) async {
    await tester.pumpWidget(const YoloApp());
    // Verify the detection screen title is shown
    expect(find.text('YOLO 目标检测'), findsOneWidget);
  });
}
