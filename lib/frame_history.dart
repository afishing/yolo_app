import 'dart:collection';

typedef FrameSummary = ({
  String model,
  int samples,
  double averageFps,
  double medianMs,
  double p95Ms,
});

/// Holds only timing values. Frames and detections never enter this buffer.
class FrameHistory {
  static const capacity = 120;
  final _windows = <String, Queue<({double fps, double ms})>>{};

  void add(String model, double fps, double ms) {
    if (!fps.isFinite || fps <= 0 || !ms.isFinite || ms <= 0) return;
    final window = _windows.putIfAbsent(model, Queue.new);
    if (window.length == capacity) window.removeFirst();
    window.addLast((fps: fps, ms: ms));
  }

  /// Calculate percentiles only when opening the sheet, never in the frame loop.
  List<FrameSummary> snapshot() {
    return _windows.entries.map((entry) {
      final window = entry.value;
      final times = window.map((frame) => frame.ms).toList()..sort();
      final n = times.length;
      return (
        model: entry.key,
        samples: n,
        averageFps: window.fold<double>(0, (sum, frame) => sum + frame.fps) / n,
        medianMs: (times[(n - 1) ~/ 2] + times[n ~/ 2]) / 2,
        p95Ms: times[(n * 0.95).ceil() - 1],
      );
    }).toList();
  }

  void clear() => _windows.clear();
}
