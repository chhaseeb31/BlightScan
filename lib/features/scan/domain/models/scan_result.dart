class ScanResult {
  final bool isDemo;
  final String? modelVersion;
  final String imagePath;
  final String diseaseName;
  final String cropName;
  final double confidenceScore;
  final Map<String, double> modelScores;
  final Map<String, double> photoQuality;
  final String severity;
  final String status;
  final String description;

  const ScanResult({
    this.isDemo = false,
    this.modelVersion,
    required this.imagePath,
    required this.diseaseName,
    required this.cropName,
    required this.confidenceScore,
    this.modelScores = const {},
    this.photoQuality = const {},
    required this.severity,
    required this.status,
    required this.description,
  });

  static Map<String, double> readScores(dynamic raw) => raw is Map
      ? {
          for (final entry in raw.entries)
            if (entry.key is String &&
                entry.value is num &&
                (entry.value as num).isFinite)
              entry.key as String: (entry.value as num).toDouble(),
        }
      : {};

  bool get hasImage => imagePath.trim().isNotEmpty;

  ScanResult copyWith({
    String? imagePath,
    String? diseaseName,
    String? cropName,
    double? confidenceScore,
    String? severity,
    String? status,
    String? description,
  }) {
    return ScanResult(
      isDemo: isDemo,
      modelVersion: modelVersion,
      modelScores: modelScores,
      photoQuality: photoQuality,
      imagePath: imagePath ?? this.imagePath,
      diseaseName: diseaseName ?? this.diseaseName,
      cropName: cropName ?? this.cropName,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      severity: severity ?? this.severity,
      status: status ?? this.status,
      description: description ?? this.description,
    );
  }

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    return ScanResult(
      isDemo: json['isDemo'] == true,
      modelVersion: json['modelVersion'] as String?,
      modelScores: ScanResult.readScores(json['modelScores']),
      photoQuality: ScanResult.readScores(json['photoQuality']),
      imagePath: json['imagePath'] as String? ?? '',
      diseaseName: json['diseaseName'] as String? ?? 'Unknown',
      cropName: json['cropName'] as String? ?? 'Unknown',
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 0.0,
      severity: json['severity'] as String? ?? 'review',
      status: json['status'] as String? ?? 'review',
      description: json['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'isDemo': isDemo,
    if (modelVersion != null) 'modelVersion': modelVersion,
    'imagePath': imagePath,
    'diseaseName': diseaseName,
    'cropName': cropName,
    'confidenceScore': confidenceScore,
    'modelScores': modelScores,
    'photoQuality': photoQuality,
    'severity': severity,
    'status': status,
    'description': description,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScanResult &&
          runtimeType == other.runtimeType &&
          imagePath == other.imagePath &&
          diseaseName == other.diseaseName &&
          cropName == other.cropName &&
          confidenceScore == other.confidenceScore &&
          severity == other.severity &&
          status == other.status &&
          description == other.description;

  @override
  int get hashCode => Object.hash(
    imagePath,
    diseaseName,
    cropName,
    confidenceScore,
    severity,
    status,
    description,
  );
}
