/// Offline TensorFlow Lite tomato-leaf classifier (V3).
///
/// Verified model contract: NHWC 1x224x224x3, float32 RGB 0..255,
/// zero-padded letterbox, softmax output [Healthy, Late Blight, Other].
/// These scores are not calibrated probabilities. Do not diagnose non-tomato
/// plants from this closed-set three-class model.
library;

export 'tomato_model_input.dart';

import 'tomato_model_input.dart';

import 'package:flutter/foundation.dart';

import 'dart:async';

import '../config/app_config.dart';

const _modelLabels = <String>[
  'Healthy',
  'Late Blight',
  'Other Tomato Conditions',
];

abstract interface class TomatoModel {
  Future<List<double>> predict(Float32List input);
  Future<void> close();
}

class MLDiseaseDetectionService {
  static MLDiseaseDetectionService? _instance;
  MLDiseaseDetectionService._();
  factory MLDiseaseDetectionService() =>
      _instance ??= MLDiseaseDetectionService._();

  Future<TomatoModel> Function()? loadModel;
  TomatoModel? _interpreter;
  Future<bool>? _loading;
  Completer<void>? _running;
  bool _closing = false;

  Future<bool> initialize() {
    if (_closing) throw StateError('Model is closing');
    if (_interpreter != null) return Future.value(true);
    return _loading ??= _loadInterpreter().whenComplete(() => _loading = null);
  }

  Future<bool> _loadInterpreter() async {
    final load = loadModel;
    if (load == null) throw StateError('Offline AI model unavailable.');
    _interpreter = await load();
    return true;
  }

  Future<DiseasePrediction> predictFromImage(
    Uint8List imageBytes, {
    double confidenceThreshold = AppConfig.mlConfidenceThreshold,
  }) async {
    if (!ImagePreprocessor.isValidImage(imageBytes)) {
      throw const FormatException(
        'Select a valid JPEG, PNG or WebP tomato-leaf photo.',
      );
    }
    if (_running != null) throw StateError('A scan is already running.');
    _running = Completer<void>();
    try {
      await initialize();
      // JPEG decoding and resize occur off the UI isolate.
      final prepared = await compute(prepareTomatoModelInput, imageBytes);
      if (prepared.length != 224 * 224 * 3) {
        throw StateError('Invalid image tensor length.');
      }
      final scores = await _interpreter!.predict(prepared);
      final prediction = classifyScores(scores, confidenceThreshold);
      if (kDebugMode) {
        final values = prediction.allPredictions.map(
          (p) => '${p.label}=${p.confidence.toStringAsFixed(6)}',
        );
        debugPrint('[BlightScan V3] ${values.join(', ')}');
      }
      return prediction;
    } finally {
      _running!.complete();
      _running = null;
    }
  }

  static DiseasePrediction classifyScores(
    List<double> scores,
    double confidenceThreshold,
  ) {
    if (scores.length != 3 ||
        scores.any((x) => !x.isFinite || x < 0 || x > 1) ||
        (scores.reduce((a, b) => a + b) - 1).abs() > 0.001) {
      throw StateError('Invalid TFLite class scores.');
    }
    var best = 0;
    for (var i = 1; i < 3; i++) {
      if (scores[i] > scores[best]) best = i;
    }
    final all = List<Prediction>.generate(
      3,
      (i) => Prediction(label: _modelLabels[i], confidence: scores[i]),
      growable: false,
    );
    final bestScore = scores[best];
    final label = bestScore < confidenceThreshold
        ? 'Uncertain Result'
        : _modelLabels[best];
    return DiseasePrediction(
      diseaseType: label,
      confidence: bestScore,
      recommendation: _recommendation(label),
      allPredictions: all,
      isHealthy: label == 'Healthy',
    );
  }

  static String _recommendation(String label) {
    switch (label) {
      case 'Healthy':
        return 'No Late Blight pattern detected in this photo. Keep monitoring.';
      case 'Late Blight':
        return 'Possible Late Blight. Seek local agronomist advice and follow the guidance.';
      case 'Other Tomato Conditions':
        return 'Not classified as Late Blight. Another tomato condition may be present; obtain expert identification.';
      default:
        return 'Uncertain result. Retake a clear tomato leaf photo and consult an expert.';
    }
  }

  DiseaseDetails getDiseaseDetails(String diseaseName) {
    if (diseaseName == 'Healthy') {
      return const DiseaseDetails(
        name: 'Healthy Tomato Leaf',
        description: 'No Late Blight pattern identified in this image. Continue monitoring the plant.',
        causes: [],
        symptoms: ['No clear disease pattern identified by this classifier'],
        treatment: [
          'Keep checking leaves regularly',
          'Water at soil level and maintain airflow',
          'Re-scan if unusual symptoms develop',
        ],
        severity: 'None',
      );
    }
    if (diseaseName == 'Late Blight') {
      return const DiseaseDetails(
        name: 'Late Blight',
        description: 'Possible Late Blight. Experimental AI assessment, not a confirmed diagnosis.',
        causes: [
          'Associated with Phytophthora infestans',
          'Cool, humid, and wet conditions encourage spread',
        ],
        symptoms: [
          'Water-soaked irregular patches',
          'Expanding brown lesions',
          'White growth under leaves in humid weather',
        ],
        treatment: [
          'Inspect nearby plants and avoid overhead watering',
          'Seek guidance from a local agricultural expert promptly',
          'Discuss appropriate locally approved control measures before applying chemicals',
          'Clean tools and handle suspicious plant material carefully',
        ],
        severity: 'High',
      );
    }
    if (diseaseName == 'Other Tomato Conditions') {
      return const DiseaseDetails(
        name: 'Other Tomato Conditions',
        description: 'This photo resembles another tomato condition from the training dataset. The exact disease is NOT identified by this three-class model.',
        causes: [],
        symptoms: [
          'Appearance differs from the learned Healthy and Late Blight classes',
        ],
        treatment: [
          'Do not assume this is Late Blight',
          'Consult an agricultural expert for an exact diagnosis',
          'Capture clear photos of both leaf surfaces and surrounding plants',
          'Avoid disease-specific chemical treatment without identification',
        ],
        severity: 'Review',
      );
    }
    return const DiseaseDetails(
      name: 'Uncertain Result',
      description: 'Unable to determine the condition reliably. Please try another clear tomato-leaf photograph.',
      causes: [],
      symptoms: [],
      treatment: [
        'Capture a sharp, well-lit tomato leaf image',
        'Try a different leaf or background',
        'Consult an expert if symptoms persist',
      ],
      severity: 'Review',
    );
  }

  Future<void> dispose() async {
    _closing = true;
    try {
      await _running?.future;
      try {
        await _loading;
      } catch (_) {
        // A failed load has no interpreter to close.
      }
      final model = _interpreter;
      _interpreter = null;
      await model?.close();
    } finally {
      _closing = false;
    }
  }
}

// Retain the misspelled alias for compatibility with existing repository code.
typedef MLDiseaseDectionService = MLDiseaseDetectionService;

class DiseasePrediction {
  final String diseaseType;
  final double confidence;
  final String recommendation;
  final List<Prediction> allPredictions;
  final bool isHealthy;

  const DiseasePrediction({
    required this.diseaseType,
    required this.confidence,
    required this.recommendation,
    required this.allPredictions,
    required this.isHealthy,
  });
}

class Prediction {
  final String label;
  final double confidence;
  const Prediction({required this.label, required this.confidence});
}

class DiseaseDetails {
  final String name;
  final String description;
  final List<String> causes;
  final List<String> symptoms;
  final List<String> treatment;
  final String severity;
  const DiseaseDetails({
    required this.name,
    required this.description,
    required this.causes,
    required this.symptoms,
    required this.treatment,
    required this.severity,
  });
}
