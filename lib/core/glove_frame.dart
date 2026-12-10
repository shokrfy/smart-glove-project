/// Turns the glove's BLE notifications into complete sensor frames.
///
/// The firmware sends one `Key:value` string per notification (e.g.
/// `Flex1:3521`). A comma-separated packet (`Flex1:3521,Flex2:3329,...`) is
/// accepted too, so a future firmware can send a whole frame at once.
class GloveFrameAssembler {
  /// Model input order. Must match ai/train.py and assets/scaler.json.
  static const List<String> features = [
    'Flex1',
    'Flex2',
    'Flex3',
    'Flex4',
    'Flex5',
    'AccX',
    'AccY',
    'AccZ',
    'GyroX',
    'GyroY',
    'GyroZ',
  ];

  final Map<String, double> _pending = {};

  /// Feeds one packet. Returns a full frame (values in [features] order) when
  /// the packet completes one, otherwise null.
  List<double>? add(String packet) {
    List<double>? complete;
    for (final part in packet.split(',')) {
      final sep = part.indexOf(':');
      if (sep <= 0) continue;
      final key = part.substring(0, sep).trim();
      if (!features.contains(key)) continue;
      final value = double.tryParse(part.substring(sep + 1).trim());
      if (value == null) continue;

      // Flex1 always starts a frame: if the previous one was cut short
      // (a lost notification), drop it instead of mixing two frames.
      if (key == features.first) _pending.clear();
      _pending[key] = value;

      if (_pending.length == features.length) {
        complete = [for (final f in features) _pending[f]!];
        _pending.clear();
      }
    }
    return complete;
  }

  void reset() => _pending.clear();
}
