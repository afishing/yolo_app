/// Tracks the model displayed by the camera separately from a requested switch.
/// YOLOView resolves [target] and reports completion asynchronously.
class ModelSelection {
  ModelSelection(this._active);

  String _active;
  String? _pending;

  String get active => _active;
  String get target => _pending ?? _active;
  bool get loading => _pending != null;

  bool request(String id) {
    if (loading || id == _active) return false;
    _pending = id;
    return true;
  }

  bool complete(String id, {required bool success}) {
    if (target != id) return false;
    if (success) _active = id;
    _pending = null;
    return true;
  }
}
