import 'dart:io';

import '../../../scan/domain/models/scan_result.dart';

/// Firestore/local-storage representation of a saved BlightScan diagnosis.
class ScanHistoryRecord {
  final String modelVersion;
  final bool isDemo;
  final String imageUrl;
  final List<String> treatmentPlan;
  final bool synced;
  final String id;
  final String userId;
  final String imagePath;
  final String diseaseName;
  final String cropName;
  final double confidenceScore;
  final Map<String, double> modelScores;
  final Map<String, double> photoQuality;
  final String severity;
  final String status;
  final String description;
  final DateTime createdAt;

  const ScanHistoryRecord({
    this.modelVersion = '',
    this.isDemo = false,
    this.imageUrl = '',
    this.treatmentPlan = const [],
    this.synced = true,
    required this.id,
    required this.userId,
    required this.imagePath,
    required this.diseaseName,
    required this.cropName,
    required this.confidenceScore,
    this.modelScores = const {},
    this.photoQuality = const {},
    required this.severity,
    required this.status,
    required this.description,
    required this.createdAt,
  });

  bool get isHealthy => status.toLowerCase() == 'healthy';

  String get displayImage =>
      imagePath.isNotEmpty && File(imagePath).existsSync()
      ? imagePath
      : imageUrl;

  ScanResult toScanResult() {
    return ScanResult(
      isDemo: isDemo,
      modelVersion: modelVersion,
      imagePath: displayImage,
      modelScores: modelScores,
      photoQuality: photoQuality,
      diseaseName: diseaseName,
      cropName: cropName,
      confidenceScore: confidenceScore,
      severity: severity,
      status: status,
      description: description,
    );
  }

  Map<String, dynamic> toLocalJson() {
    return {
      'modelVersion': modelVersion,
      'isDemo': isDemo,
      'imageUrl': imageUrl,
      'treatmentPlan': treatmentPlan,
      'synced': synced,
      'id': id,
      'userId': userId,
      'imagePath': imagePath,
      'diseaseName': diseaseName,
      'cropName': cropName,
      'confidenceScore': confidenceScore,
      'modelScores': modelScores,
      'photoQuality': photoQuality,
      'severity': severity,
      'status': status,
      'description': description,
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }

  factory ScanHistoryRecord.fromLocalJson(Map<String, dynamic> json) {
    return ScanHistoryRecord(
      modelVersion: json['modelVersion'] as String? ?? '',
      isDemo: json['isDemo'] == true,
      imageUrl: json['imageUrl'] as String? ?? '',
      treatmentPlan: (json['treatmentPlan'] as List? ?? [])
          .whereType<String>()
          .toList(),
      synced: json['synced'] as bool? ?? true,
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      modelScores: ScanResult.readScores(json['modelScores']),
      photoQuality: ScanResult.readScores(json['photoQuality']),
      imagePath: json['imagePath'] as String? ?? '',
      diseaseName: json['diseaseName'] as String? ?? 'Unknown',
      cropName: json['cropName'] as String? ?? 'Tomato',
      confidenceScore: _readDouble(json['confidenceScore']),
      severity: json['severity'] as String? ?? 'unknown',
      status: json['status'] as String? ?? 'unknown',
      description: json['description'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  static double _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
