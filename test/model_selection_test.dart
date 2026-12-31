import 'package:flutter_test/flutter_test.dart';
import 'package:yolo_app/model_selection.dart';

void main() {
  test('a pending model becomes active only after a successful callback', () {
    final selection = ModelSelection('local');
    expect(selection.request('local'), isFalse);
    expect(selection.request('n'), isTrue);
    expect(selection.target, 'n');
    expect(selection.active, 'local');
    expect(selection.loading, isTrue);
    expect(selection.request('s'), isFalse);
    expect(selection.complete('local', success: true), isFalse);
    expect(selection.complete('n', success: true), isTrue);
    expect(selection.active, 'n');
    expect(selection.loading, isFalse);
  });

  test('a failure keeps the last working model and allows a retry', () {
    final selection = ModelSelection('local');
    selection.request('n');
    expect(selection.complete('n', success: false), isTrue);
    expect(selection.loading, isFalse);
    expect(selection.target, 'local');
    expect(selection.active, 'local');
    expect(selection.request('n'), isTrue);
    expect(selection.complete('n', success: true), isTrue);
    expect(selection.complete('local', success: false), isFalse);
    expect(selection.target, 'n');
  });
}
