import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;

import 'tomato_model_input.dart';

import 'image_quality_config.dart';
import 'image_quality_result.dart';
import 'app_logger.dart';

/// ImageQualityLevel - Classification of overall image quality
enum ImageQualityLevel { good, moderate, poor }

/// ImageQualityClassifier - Classifies image quality into levels
/// Provides real-time quality assessment with actionable feedback
enum LeafSuitability { tomatoLeaf, otherPlant, nonLeaf }

abstract interface class LeafSuitabilityModel {
  Future<LeafSuitability> classify(Uint8List image);
}

class PhotoMeasurements {
  final int width, height;
  final double brightness, darkFraction, whiteFraction, variance;
  const PhotoMeasurements(
    this.width,
    this.height,
    this.brightness,
    this.darkFraction,
    this.whiteFraction,
    this.variance,
  );
}

PhotoMeasurements measurePhoto(Uint8List bytes) {
  final image = decodeTomatoPhoto(bytes);
  var sum = 0.0, squares = 0.0;
  var count = 0, dark = 0, white = 0;
  final dx = (image.width ~/ 96).clamp(1, image.width);
  final dy = (image.height ~/ 96).clamp(1, image.height);
  for (var y = dy ~/ 2; y < image.height; y += dy) {
    for (var x = dx ~/ 2; x < image.width; x += dx) {
      final p = image.getPixel(x, y);
      final l = .2126 * p.r + .7152 * p.g + .0722 * p.b;
      sum += l;
      squares += l * l;
      count++;
      if (l < 12) dark++;
      if (l > 247) white++;
    }
  }
  final mean = sum / count;
  return PhotoMeasurements(
    image.width,
    image.height,
    mean,
    dark / count,
    white / count,
    (squares / count - mean * mean).clamp(0, double.infinity),
  );
}

class ImageQualityClassifier {
  final ImageQualityConfig config;

  final LeafSuitabilityModel? suitabilityModel;
  // Disabled until a separately trained, validated model is supplied.
  final bool enableSuitabilityCheck;
  ImageQualityClassifier({
    ImageQualityConfig? config,
    this.suitabilityModel,
    this.enableSuitabilityCheck = false,
  }) : config = config ?? const ImageQualityConfig();

  /// Classify image quality from bytes
  Future<ImageQualityClassification> classify(
    Uint8List bytes, {
    required String fileName,
  }) async {
    final stopwatch = Stopwatch()..start();

    try {
      final sample = await compute(measurePhoto, bytes);
      final metrics = assess(sample);
      final gate = suitabilityModel;
      if (enableSuitabilityCheck &&
          !metrics.any((m) => m.status == QualityStatus.failed) &&
          (gate == null ||
              await gate.classify(bytes) != LeafSuitability.tomatoLeaf)) {
        metrics.add(
          const QualityMetric(
            name: 'suitability',
            status: QualityStatus.failed,
            message: 'Please select a clear tomato leaf photo.',
          ),
        );
      }
      final level = _determineQualityLevel(metrics);
      final suggestions = _generateSuggestions(metrics);

      stopwatch.stop();

      appLogger.info(
        'Image quality classified: ${level.name}',
        tag: 'ImageQuality',
        extra: {
          'level': level.name,
          'processingTimeMs': stopwatch.elapsedMilliseconds,
          'metricsCount': metrics.length,
        },
      );

      return ImageQualityClassification(
        level: level,
        metrics: metrics,
        suggestions: suggestions,
        processingTime: stopwatch.elapsed,
        isAcceptable: level != ImageQualityLevel.poor,
      );
    } catch (e, stack) {
      stopwatch.stop();
      appLogger.error(
        'Quality classification failed',
        tag: 'ImageQuality',
        error: e,
        stackTrace: stack,
      );

      return ImageQualityClassification(
        level: ImageQualityLevel.poor,
        metrics: [],
        suggestions: [
          e is FormatException
              ? e.message
              : 'Unable to analyze image. Please try again.',
        ],
        processingTime: stopwatch.elapsed,
        isAcceptable: false,
        error: e.runtimeType.toString(),
      );
    }
  }

  Future<ImageQualityClassification> classifyQuick(
    Uint8List bytes, {
    required String fileName,
  }) => classify(bytes, fileName: fileName);

  List<QualityMetric> assess(PhotoMeasurements p) {
    final tiny = p.width < 32 || p.height < 32;
    final small =
        p.width < config.minWidth && p.height < config.minWidth ||
        p.width < config.minHeight ||
        p.height < config.minHeight;
    final dark = p.darkFraction >= .99 && p.brightness < 13;
    final white = p.whiteFraction >= .99 && p.brightness > 246;
    return [
      QualityMetric(
        name: 'resolution',
        status: tiny
            ? QualityStatus.failed
            : small
            ? QualityStatus.warning
            : QualityStatus.passed,
        message: tiny
            ? 'Choose a larger photo.'
            : small
            ? 'Small photo: ${p.width} × ${p.height} px'
            : 'Photo resolution is usable.',
      ),
      if (config.enableBrightnessCheck)
        QualityMetric(
          name: 'brightness',
          status: dark || white ? QualityStatus.failed : QualityStatus.passed,
          value: p.brightness,
          message: dark
              ? 'Image too dark'
              : white
              ? 'Image overexposed'
              : 'Size and lighting look OK',
          suggestion: dark
              ? 'Improve lighting and avoid shadows'
              : white
              ? 'Reduce brightness or avoid direct sunlight'
              : null,
        ),
    ];
  }

  ImageQualityLevel _determineQualityLevel(List<QualityMetric> metrics) {
    if (metrics.isEmpty) {
      return ImageQualityLevel.poor;
    }

    final failedCount = metrics
        .where((m) => m.status == QualityStatus.failed)
        .length;
    final warningCount = metrics
        .where((m) => m.status == QualityStatus.warning)
        .length;
    final passedCount = metrics
        .where((m) => m.status == QualityStatus.passed)
        .length;

    // If any critical metric fails, classify as poor
    if (failedCount > 0) {
      return ImageQualityLevel.poor;
    }

    // If more than half have warnings, classify as moderate
    if (warningCount > passedCount) {
      return ImageQualityLevel.moderate;
    }

    // If all passed with no warnings, classify as good
    if (warningCount == 0 && passedCount == metrics.length) {
      return ImageQualityLevel.good;
    }

    // Default to moderate
    return ImageQualityLevel.moderate;
  }

  List<String> _generateSuggestions(List<QualityMetric> metrics) {
    return [
      for (final metric in metrics)
        if (metric.status != QualityStatus.passed)
          metric.suggestion ?? metric.message,
    ];
  }
}

/// ImageQualityClassification - Complete quality assessment result
class ImageQualityClassification {
  final ImageQualityLevel level;
  final List<QualityMetric> metrics;
  final List<String> suggestions;
  final Duration processingTime;
  final bool isAcceptable;
  final String? error;

  const ImageQualityClassification({
    required this.level,
    required this.metrics,
    required this.suggestions,
    required this.processingTime,
    required this.isAcceptable,
    this.error,
  });

  Map<String, dynamic> toJson() => {
    'level': level.name,
    'metrics': metrics.map((m) => m.toJson()).toList(),
    'suggestions': suggestions,
    'processingTimeMs': processingTime.inMilliseconds,
    'isAcceptable': isAcceptable,
    'error': error,
  };
}
