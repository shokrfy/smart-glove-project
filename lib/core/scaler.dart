import 'dart:convert';

/// The StandardScaler fitted in ai/train.py, loaded from assets/scaler.json,
/// so live readings are scaled exactly the way the training data was.
class FeatureScaler {
  FeatureScaler({required this.features, required this.mean, required this.std})
    : assert(mean.length == features.length && std.length == features.length);

  final List<String> features;
  final List<double> mean;
  final List<double> std;

  factory FeatureScaler.fromJson(String source) {
    final map = jsonDecode(source) as Map<String, dynamic>;
    List<double> numbers(String key) => (map[key] as List).map((v) => (v as num).toDouble()).toList();
    return FeatureScaler(
      features: (map['features'] as List).cast<String>(),
      mean: numbers('mean'),
      std: numbers('std'),
    );
  }

  List<double> transform(List<double> raw) {
    if (raw.length != mean.length) {
      throw ArgumentError('Expected ${mean.length} values, got ${raw.length}');
    }
    return [for (var i = 0; i < raw.length; i++) (raw[i] - mean[i]) / (std[i] == 0 ? 1 : std[i])];
  }
}
