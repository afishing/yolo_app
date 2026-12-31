import 'package:flutter_test/flutter_test.dart';
import 'package:yolo_app/frame_history.dart';

void main() {
  test(
    'summarizes each model separately without changing earlier snapshots',
    () {
      final history = FrameHistory();
      for (var i = 1; i <= 20; i++) {
        history.add('n', i.toDouble(), i.toDouble());
      }
      history.add('s', 30, 8);
      final rows = history.snapshot();
      expect(rows.first.averageFps, 10.5);
      expect(rows.first.medianMs, 10.5);
      expect(rows.first.p95Ms, 19);
      expect(rows.last.p95Ms, 8);
      expect(rows.last.samples, 1);
      history.clear();
      expect(history.snapshot(), isEmpty);
      expect(rows.length, 2);
    },
  );

  test('filters invalid readings and evicts the oldest sample', () {
    final history = FrameHistory();
    for (final value in [double.nan, double.infinity, 0.0, -1.0]) {
      history.add('bad', value, 20);
      history.add('bad', 20, value);
    }
    history.add('n', 1, 200);
    for (var i = 0; i < FrameHistory.capacity; i++) {
      history.add('n', 30, 4);
    }
    final row = history.snapshot().single;
    expect(row.samples, 120);
    expect(row.averageFps, 30);
    expect(row.medianMs, 4);
    expect(row.p95Ms, 4);
  });
}
