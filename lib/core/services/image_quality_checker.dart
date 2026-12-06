import 'dart:async';

import 'image_quality_classifier.dart';

import 'package:flutter/foundation.dart';

import 'image_quality_config.dart';
import 'image_quality_result.dart';
import 'app_logger.dart';

/// ImageQualityChecker - Comprehensive image quality validation system
/// Validates images against multiple quality metrics within 2-second time limit
class ImageQualityChecker {
  final ImageQualityConfig config;
  final Stopwatch _stopwatch = Stopwatch();

  ImageQualityChecker({ImageQualityConfig? config})
    : config = config ?? const ImageQualityConfig();

  /// Validate image from bytes
  Future<ImageQualityResult> validateFromBytes(
    Uint8List bytes, {
    required String fileName,
    String? imageId,
  }) async {
    _stopwatch.reset();
    _stopwatch.start();

    final id = imageId ?? DateTime.now().millisecondsSinceEpoch.toString();
    final List<QualityMetric> metrics = [];

    try {
      metrics.add(_checkFileFormat(fileName));
      metrics.add(_checkFileSize(bytes.length));
      PhotoMeasurements? photo;
      try {
        final measured = await compute(measurePhoto, bytes);
        photo = measured;
        metrics.addAll(ImageQualityClassifier(config: config).assess(measured));
      } catch (_) {
        metrics.add(
          const QualityMetric(
            name: 'resolution',
            status: QualityStatus.failed,
            message: 'Unable to read photo.',
            suggestion: 'Select a JPEG, PNG or WebP photo.',
          ),
        );
      }
      _stopwatch.stop();

      final isValid = !metrics.any((m) => m.status == QualityStatus.failed);

      return ImageQualityResult(
        imageId: id,
        fileName: fileName,
        fileSizeBytes: bytes.length,
        format: _getFormat(fileName),
        width: photo?.width ?? 0,
        height: photo?.height ?? 0,
        colorDepth: photo == null ? 0 : 24,
        metrics: metrics,
        timestamp: DateTime.now(),
        processingTime: _stopwatch.elapsed,
        isValid: isValid,
        overallMessage: _generateOverallMessage(isValid, metrics),
      );
    } catch (e, stack) {
      _stopwatch.stop();
      appLogger.error(
        'Image quality validation failed',
        tag: 'ImageQuality',
        error: e,
        stackTrace: stack,
      );

      return ImageQualityResult(
        imageId: id,
        fileName: fileName,
        fileSizeBytes: bytes.length,
        format: _getFormat(fileName),
        width: 0,
        height: 0,
        colorDepth: 0,
        metrics: [
          QualityMetric(
            name: 'validation_error',
            status: QualityStatus.failed,
            message: 'Failed to process image: $e',
            suggestion: 'Ensure the image is valid and try again',
          ),
        ],
        timestamp: DateTime.now(),
        processingTime: _stopwatch.elapsed,
        isValid: false,
        overallMessage: 'Image validation failed due to processing error',
      );
    }
  }

  /// Validate multiple images in batch
  Future<BatchQualityResult> validateBatch(
    List<BatchImageData> images, {
    String? batchId,
  }) async {
    final startTime = DateTime.now();
    final id = batchId ?? 'batch_${startTime.millisecondsSinceEpoch}';

    appLogger.info(
      'Starting batch validation',
      tag: 'ImageQuality',
      extra: {'batchId': id, 'imageCount': images.length},
    );

    final results = <ImageQualityResult>[];
    int validCount = 0;
    int invalidCount = 0;

    for (final image in images) {
      final result = await validateFromBytes(
        image.bytes,
        fileName: image.fileName,
        imageId: image.imageId,
      );
      results.add(result);

      if (result.isValid) {
        validCount++;
      } else {
        invalidCount++;
      }

      if (_stopwatch.elapsed > config.maxProcessingTime) {
        appLogger.warning(
          'Batch processing time exceeded limit',
          tag: 'ImageQuality',
        );
      }
    }

    final endTime = DateTime.now();

    final batchResult = BatchQualityResult(
      batchId: id,
      startTime: startTime,
      endTime: endTime,
      totalImages: images.length,
      validImages: validCount,
      invalidImages: invalidCount,
      results: results,
      totalProcessingTime: endTime.difference(startTime),
    );

    appLogger.info(
      'Batch validation completed',
      tag: 'ImageQuality',
      extra: {
        'batchId': id,
        'validImages': validCount,
        'invalidImages': invalidCount,
        'totalTimeMs': batchResult.totalProcessingTime.inMilliseconds,
      },
    );

    return batchResult;
  }

  QualityMetric _checkFileFormat(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    final isValid = config.allowedFormats.contains(extension);

    return QualityMetric(
      name: 'file_format',
      status: isValid ? QualityStatus.passed : QualityStatus.failed,
      message: isValid
          ? 'Format .$extension is supported'
          : 'Format .$extension is not supported',
      value: isValid ? 1.0 : 0.0,
      threshold: 1.0,
      suggestion: isValid ? null : 'Upload image in JPEG, PNG, or WebP format',
    );
  }

  QualityMetric _checkFileSize(int bytes) {
    final sizeKB = bytes / 1024;
    final sizeMB = bytes / (1024 * 1024);
    final minBytes = config.minFileSizeKB * 1024;
    final maxBytes = config.maxFileSizeMB * 1024 * 1024;

    QualityStatus status;
    String message;
    String? suggestion;

    if (bytes < minBytes) {
      status = QualityStatus.failed;
      message =
          'File size (${sizeKB.toStringAsFixed(1)}KB) is below minimum (${config.minFileSizeKB}KB)';
      suggestion = 'Increase image resolution or save at higher quality';
    } else if (bytes > maxBytes) {
      status = QualityStatus.failed;
      message =
          'File size (${sizeMB.toStringAsFixed(2)}MB) exceeds maximum (${config.maxFileSizeMB}MB)';
      suggestion = 'Compress the image or reduce resolution';
    } else {
      status = QualityStatus.passed;
      message =
          'File size (${sizeKB.toStringAsFixed(1)}KB) is within acceptable range';
    }

    return QualityMetric(
      name: 'file_size',
      status: status,
      message: message,
      value: sizeKB,
      threshold: config.minFileSizeKB.toDouble(),
      suggestion: suggestion,
    );
  }

  String _getFormat(String fileName) {
    return fileName.split('.').last.toLowerCase();
  }

  String _generateOverallMessage(bool isValid, List<QualityMetric> metrics) {
    if (isValid) {
      final warnings = metrics.where((m) => m.status == QualityStatus.warning);
      if (warnings.isEmpty) {
        return 'Image quality is excellent';
      }
      return 'Image quality is acceptable with ${warnings.length} warning(s)';
    }

    final failures = metrics.where((m) => m.status == QualityStatus.failed);
    if (failures.isEmpty) {
      return 'Image quality failed';
    }

    final messages = failures.map((f) => f.name).take(3).join(', ');
    return 'Image quality issues: $messages';
  }
}

/// Data class for batch processing
class BatchImageData {
  final Uint8List bytes;
  final String fileName;
  final String? imageId;

  const BatchImageData({
    required this.bytes,
    required this.fileName,
    this.imageId,
  });
}
