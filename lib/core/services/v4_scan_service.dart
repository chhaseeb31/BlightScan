import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ml_disease_detection_service.dart';
import 'native_tomato_model.dart';
import 'v4_model_contract.dart';
import 'v4_model_input.dart';

enum TomatoGateDecision { retake, uncertain, accept }

const v4GateRetake =
    'The photo may show a different plant. Retake a clear tomato-leaf photo.';
const v4GateUncertain =
    'Tomato leaf unclear. Retake a sharp photo of one tomato leaf.';
const v4Unavailable = 'Unable to analyze image. Reopen BlightScan and retry.';

class V4ScanService {
  static final instance = V4ScanService();
  static const gateAcceptMinimum = .75;
  static const gateRetakeMaximum = .25;
  static const diseaseReviewMinimum = .65;

  Future<void>? _loading;
  (TomatoModel, TomatoModel)? _models;
  Future<V4ScanOutcome>? _active;
  bool _closing = false;

  Future<void> initialize() {
    if (_closing) throw StateError('V4 scan service is closing.');
    if (_models != null) return Future.value();
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    V4ModelContract.validateMetadata(
      await rootBundle.loadString(
        '$v4AssetDirectory/v4_09_export_metadata.json',
      ),
    );
    final gate = await NativeTomatoModel.loadV4(V4ModelContract.gate);
    try {
      final disease = await NativeTomatoModel.loadV4(V4ModelContract.disease);
      _models = (gate, disease);
    } catch (_) {
      await gate.close();
      rethrow;
    }
  }

  Future<V4ScanOutcome> analyze(Uint8List bytes, int requestId) async {
    if (_closing || _active != null) throw StateError('V4 scanner is busy.');
    final operation = _analyze(bytes, requestId);
    _active = operation;
    try {
      return await operation;
    } finally {
      _active = null;
    }
  }

  Future<V4ScanOutcome> _analyze(Uint8List bytes, int requestId) async {
    await initialize();
    final (gate, disease) = _models!;
    final input = await compute(prepareV4ModelInput, bytes);
    final timer = Stopwatch()..start();
    final gateScores = await gate.predict(input);
    final decision = decideGate(gateScores);
    if (kDebugMode) {
      debugPrint(
        '[BlightScan V4 #$requestId] gate=${decision.name} scores=$gateScores ms=${timer.elapsedMilliseconds}',
      );
    }
    if (decision != TomatoGateDecision.accept) {
      return (decision: decision, prediction: null);
    }
    timer.reset();
    final scores = await disease.predict(input);
    final prediction = classifyDisease(scores);
    if (kDebugMode) {
      debugPrint(
        '[BlightScan V4 #$requestId] disease=$scores ms=${timer.elapsedMilliseconds}',
      );
    }
    return (decision: decision, prediction: prediction);
  }

  static TomatoGateDecision decideGate(List<double> scores) {
    _validateScores(scores, V4ModelContract.gate);
    final tomato = scores[1];
    if (tomato >= gateAcceptMinimum) return TomatoGateDecision.accept;
    if (tomato <= gateRetakeMaximum) return TomatoGateDecision.retake;
    return TomatoGateDecision.uncertain;
  }

  static DiseasePrediction classifyDisease(List<double> scores) {
    const contract = V4ModelContract.disease;
    _validateScores(scores, contract);
    var best = 0;
    for (var i = 1; i < scores.length; i++) {
      if (scores[i] > scores[best]) best = i;
    }
    final score = scores[best];
    final label = score < diseaseReviewMinimum
        ? 'Uncertain Result'
        : contract.labels[best];
    return DiseasePrediction(
      diseaseType: label,
      confidence: score,
      recommendation: 'Use this experimental score as a screening result.',
      allPredictions: [
        for (var i = 0; i < scores.length; i++)
          Prediction(label: contract.labels[i], confidence: scores[i]),
      ],
      isHealthy: label == 'Healthy',
    );
  }

  static void _validateScores(List<double> scores, V4ModelContract contract) {
    if (scores.length != contract.labels.length ||
        scores.any((score) => !score.isFinite || score < 0 || score > 1) ||
        (scores.fold(0.0, (sum, score) => sum + score) - 1).abs() > .001) {
      throw StateError('Invalid V4 model scores.');
    }
  }

  Future<void> dispose() async {
    if (_closing) return;
    _closing = true;
    try {
      try {
        await _active;
      } catch (_) {
        // The scan caller handles failures.
      }
      try {
        await _loading;
      } catch (_) {
        // A failed startup closes any partially loaded model.
      }
      final models = _models;
      _models = null;
      if (models != null) {
        try {
          await models.$1.close();
        } finally {
          await models.$2.close();
        }
      }
    } finally {
      _closing = false;
    }
  }
}

typedef V4ScanOutcome = ({
  TomatoGateDecision decision,
  DiseasePrediction? prediction,
});
