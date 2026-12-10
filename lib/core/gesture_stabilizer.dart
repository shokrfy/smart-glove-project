/// One model output: the most likely gesture and how sure the model is.
class Prediction {
  const Prediction(this.label, this.confidence);
  final String label;
  final double confidence;

  @override
  String toString() => '$label (${(confidence * 100).toStringAsFixed(0)}%)';
}

/// The glove sends about 10 frames a second, and the model classifies every
/// one of them, including the in-between hand positions. This filter only
/// lets a gesture through when it is held: the same label, confident enough,
/// several frames in a row. It then stays quiet for that gesture until the
/// hand changes or [repeatAfter] has passed, so one sign is spoken once.
class GestureStabilizer {
  GestureStabilizer({
    this.minConfidence = 0.8,
    this.requiredStreak = 4,
    this.repeatAfter = const Duration(seconds: 3),
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  double minConfidence;
  int requiredStreak;
  Duration repeatAfter;
  final DateTime Function() _now;

  String? _candidate;
  int _streak = 0;
  String? _lastEmitted;
  DateTime? _lastEmittedAt;

  /// Returns the gesture to announce, or null if nothing new is held yet.
  String? add(Prediction p) {
    if (p.confidence < minConfidence) {
      _candidate = null;
      _streak = 0;
      return null;
    }

    if (p.label == _candidate) {
      _streak++;
    } else {
      _candidate = p.label;
      _streak = 1;
    }
    if (_streak < requiredStreak) return null;

    final now = _now();
    final sameAsLast = p.label == _lastEmitted;
    final tooSoon = _lastEmittedAt != null && now.difference(_lastEmittedAt!) < repeatAfter;
    if (sameAsLast && tooSoon) return null;

    _lastEmitted = p.label;
    _lastEmittedAt = now;
    _streak = 0;
    return p.label;
  }

  void reset() {
    _candidate = null;
    _streak = 0;
    _lastEmitted = null;
    _lastEmittedAt = null;
  }
}
