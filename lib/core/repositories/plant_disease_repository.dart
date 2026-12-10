/// BlightScan Tomato Late Blight detection repository/service
/// Handles business logic and data flow for disease detection
library;

import 'package:flutter/foundation.dart';

import '../services/ml_disease_detection_service.dart';
import '../services/image_quality_classifier.dart';
import '../services/image_quality_config.dart';
import '../config/app_config.dart';
import '../services/v4_model_contract.dart';
import '../services/v4_scan_service.dart';

int _nextScanRequestId = 0;

class PlantDiseaseRepository {
  static PlantDiseaseRepository? _instance;
  final MLDiseaseDectionService _mlService = MLDiseaseDectionService();

  PlantDiseaseRepository._();

  factory PlantDiseaseRepository() {
    _instance ??= PlantDiseaseRepository._();
    return _instance!;
  }

  bool _initialized = false;

  /// Initialize disease detection
  Future<bool> initialize() async {
    if (_initialized) return true;
    _initialized = await _mlService.initialize();
    return _initialized;
  }

  /// Analyze a tomato leaf image for Late Blight.
  /// A supplied acceptedQuality is valid only for the same immutable-in-use
  /// byte snapshot already checked by ScanController.
  Future<DiseaseAnalysisResult> analyzeImage(
    Uint8List imageBytes, {
    ImageQualityClassification? acceptedQuality,
  }) async {
    final requestId = ++_nextScanRequestId;
    // Do not silently use the old compressed-byte heuristic if the real model is disabled.
    if (AppConfig.usesFallbackModel) {
      return DiseaseAnalysisResult.failure(
        'Disease detection is not available yet: the trained model has not been installed. No diagnosis was made.',
      );
    }
    final quality =
        acceptedQuality ??
        await ImageQualityClassifier(
          config: ImageQualityConfig.plantAnalysis,
          checkLowInformation: useExperimentalV4,
        ).classify(imageBytes, fileName: 'photo');
    if (!quality.isAcceptable) {
      return DiseaseAnalysisResult.failure(
        quality.suggestions.isEmpty
            ? 'Invalid image. Please try another.'
            : quality.suggestions.first,
      );
    }
    if (useExperimentalV4) {
      try {
        final result = await V4ScanService.instance.analyze(
          imageBytes,
          requestId,
        );
        final prediction = result.prediction;
        if (prediction == null) {
          return DiseaseAnalysisResult.retake(result.decision);
        }
        final label = prediction.diseaseType;
        return DiseaseAnalysisResult.success(
          prediction: prediction,
          details: DiseaseDetails(
            name: label,
            description: switch (label) {
              'Healthy' => 'The photo resembles the healthy examples. Continue monitoring nearby leaves.',
              'Uncertain Result' => 'The model score was inconclusive. Retake a clear photo or ask a local agricultural adviser.',
              _ => 'The photo resembles this condition in the model examples. Ask a local agricultural adviser to confirm.',
            },
            causes: const [],
            symptoms: const [],
            treatment: const [
              'Show both sides of the leaf to a local agricultural adviser.',
            ],
            severity: 'not assessed',
          ),
        );
      } catch (error) {
        if (kDebugMode) {
          debugPrint(
            '[BlightScan V4 #$requestId] Analysis failed: ${error.runtimeType}',
          );
        }
        return DiseaseAnalysisResult.failure(v4Unavailable);
      }
    }
    if (!_initialized) {
      try {
        _initialized = await initialize();
        if (!_initialized) {
          return DiseaseAnalysisResult.failure(
            'Offline AI model could not be loaded.',
          );
        }
      } catch (e) {
        if (kDebugMode) debugPrint('Model load failed: ${e.runtimeType}');
        return DiseaseAnalysisResult.failure(
          'The offline model could not start. Reopen BlightScan and retry.',
        );
      }
    }

    try {
      // Validate image
      if (!ImagePreprocessor.isValidImage(imageBytes)) {
        return DiseaseAnalysisResult.failure(
          'Invalid image. Please try another.',
        );
      }

      // Get prediction
      final prediction = await _mlService.predictFromImage(imageBytes);

      // Get disease details
      final details = _mlService.getDiseaseDetails(prediction.diseaseType);

      return DiseaseAnalysisResult.success(
        prediction: prediction,
        details: details,
      );
    } on FormatException catch (e) {
      return DiseaseAnalysisResult.failure(e.message);
    } catch (e) {
      if (kDebugMode) debugPrint('Prediction failed: ${e.runtimeType}');
      return DiseaseAnalysisResult.failure(
        'The offline model could not finish this scan. Retry analysis.',
      );
    }
  }

  /// Get expert recommendations for a disease
  List<String> getRecommendations(String diseaseType) {
    final details = _mlService.getDiseaseDetails(diseaseType);
    return details.treatment;
  }

  Future<void> dispose() async {
    await _mlService.dispose();
    _initialized = false;
  }
}

/// Analysis result wrapper
class DiseaseAnalysisResult {
  final bool success;
  final DiseasePrediction? prediction;
  final DiseaseDetails? details;
  final String? errorMessage;
  final TomatoGateDecision? retakeDecision;

  const DiseaseAnalysisResult({
    required this.success,
    this.prediction,
    this.details,
    this.errorMessage,
    this.retakeDecision,
  });

  factory DiseaseAnalysisResult.retake(TomatoGateDecision decision) =>
      DiseaseAnalysisResult(success: false, retakeDecision: decision);

  factory DiseaseAnalysisResult.success({
    required DiseasePrediction prediction,
    required DiseaseDetails details,
  }) {
    return DiseaseAnalysisResult(
      success: true,
      prediction: prediction,
      details: details,
    );
  }

  factory DiseaseAnalysisResult.failure(String message) {
    return DiseaseAnalysisResult(success: false, errorMessage: message);
  }
}
