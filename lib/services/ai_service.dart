import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../core/gesture_stabilizer.dart';
import '../core/scaler.dart';

/// Runs the gesture model (assets/gesture_model.tflite) on the phone.
/// The model, its labels and its scaler all come from ai/train.py.
class AIService {
  AIService._();
  static final AIService instance = AIService._();

  final _log = Logger();
  Interpreter? _interpreter;
  FeatureScaler? _scaler;
  List<String> _labels = const [];
  Future<void>? _loading;

  bool get isLoaded => _interpreter != null && _scaler != null;
  List<String> get labels => _labels;

  /// Safe to call more than once: the model is loaded a single time.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      _scaler = FeatureScaler.fromJson(await rootBundle.loadString('assets/scaler.json'));
      _labels =
          (await rootBundle.loadString(
            'assets/gesture_labels.txt',
          )).split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
      _interpreter = await Interpreter.fromAsset(
        'assets/gesture_model.tflite',
        options: InterpreterOptions()..threads = 2,
      );

      final outputs = _interpreter!.getOutputTensor(0).shape.last;
      if (outputs != _labels.length) {
        _log.w('Model has $outputs outputs but there are ${_labels.length} labels');
      }
      _log.i('Gesture model ready: ${_labels.length} gestures');
    } catch (e) {
      _loading = null;
      _log.e('Could not load the gesture model: $e');
      rethrow;
    }
  }

  /// [raw] is one sensor frame in GloveFrameAssembler.features order.
  Prediction? predict(List<double> raw) {
    final interpreter = _interpreter;
    final scaler = _scaler;
    if (interpreter == null || scaler == null) return null;

    final input = [scaler.transform(raw)];
    final output = [List<double>.filled(_labels.length, 0)];
    interpreter.run(input, output);

    final probs = output.first;
    var best = 0;
    for (var i = 1; i < probs.length; i++) {
      if (probs[i] > probs[best]) best = i;
    }
    return Prediction(_labels[best], probs[best]);
  }
}
