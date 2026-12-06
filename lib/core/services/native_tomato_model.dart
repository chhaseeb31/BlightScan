import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../config/app_config.dart';
import 'ml_disease_detection_service.dart';

class NativeTomatoModel implements TomatoModel {
  final Interpreter interpreter;
  NativeTomatoModel._(this.interpreter);

  static Future<TomatoModel> load() async {
    final options = InterpreterOptions()..threads = 2;
    late final Interpreter interpreter;
    try {
      interpreter = await Interpreter.fromAsset(
        AppConfig.mlModelAssetPath,
        options: options,
      );
    } finally {
      options.delete();
    }
    try {
      final input = interpreter.getInputTensor(0);
      final output = interpreter.getOutputTensor(0);
      if (!listEquals(input.shape, [1, 224, 224, 3]) ||
          !listEquals(output.shape, [1, 3]) ||
          input.type != TensorType.float32 ||
          output.type != TensorType.float32) {
        throw StateError(
          'Unexpected TFLite model shape/type. Check exported model.',
        );
      }
      return NativeTomatoModel._(interpreter);
    } catch (_) {
      interpreter.close();
      rethrow;
    }
  }

  @override
  Future<List<double>> predict(Float32List rgb) =>
      compute(_run, (interpreter.address, rgb));

  static List<double> _run((int, Float32List) request) {
    final model = Interpreter.fromAddress(request.$1, allocated: true);
    final scores = Float32List(3);
    // Copy scores before leaving this worker. The service owns the interpreter
    // and serializes calls until this future completes.
    model.run(request.$2.buffer, scores.buffer);
    return scores;
  }

  @override
  Future<void> close() async {
    interpreter.close();
  }
}
