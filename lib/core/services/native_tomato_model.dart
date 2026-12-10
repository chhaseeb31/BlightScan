import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../config/app_config.dart';
import 'ml_disease_detection_service.dart';
import 'v4_model_contract.dart';

class NativeTomatoModel implements TomatoModel {
  final Interpreter interpreter;
  final int classCount;
  NativeTomatoModel._(this.interpreter, this.classCount);

  static Future<TomatoModel> load() => _load(3, null);

  static Future<TomatoModel> loadV4(V4ModelContract contract) async =>
      _load(contract.labels.length, await contract.loadVerifiedBytes());

  static Future<TomatoModel> _load(
    int classCount,
    Uint8List? verifiedBytes,
  ) async {
    final options = InterpreterOptions()..threads = 2;
    late final Interpreter interpreter;
    try {
      interpreter = verifiedBytes == null
          ? await Interpreter.fromAsset(
              AppConfig.mlModelAssetPath,
              options: options,
            )
          : Interpreter.fromBuffer(verifiedBytes, options: options);
    } finally {
      options.delete();
    }
    try {
      final input = interpreter.getInputTensor(0);
      final output = interpreter.getOutputTensor(0);
      if (interpreter.getInputTensors().length != 1 ||
          interpreter.getOutputTensors().length != 1 ||
          !listEquals(input.shape, v4InputShape) ||
          !listEquals(output.shape, [1, classCount]) ||
          input.type != TensorType.float32 ||
          output.type != TensorType.float32) {
        throw StateError(
          'Unexpected TFLite model shape/type. Check exported model.',
        );
      }
      return NativeTomatoModel._(interpreter, classCount);
    } catch (_) {
      interpreter.close();
      rethrow;
    }
  }

  @override
  Future<List<double>> predict(Float32List rgb) =>
      compute(_run, (interpreter.address, rgb, classCount));

  static List<double> _run((int, Float32List, int) request) {
    final model = Interpreter.fromAddress(request.$1, allocated: true);
    final scores = Float32List(request.$3);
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
