import '../../../scan/domain/models/scan_result.dart';
import 'disease_result_model.dart';

DiseaseResult guidanceForScan(ScanResult s) => DiseaseResult(
  cropName: s.cropName,
  diseaseName: s.diseaseName,
  diseaseImageUrl: '',
  confidenceScore: s.confidenceScore,
  severity: s.severity,
  status: s.status,
  description: s.description,
  treatments: s.modelVersion == 'V4' ? _v4Treatments : _treatmentsFor(s.status),
  preventionTips: s.modelVersion == 'V4' ? _v4Prevention : _preventionFor(),
  details: s.modelVersion == 'V4' ? _v4Details(s) : _detailsFor(s.status),
);

final _v4Treatments = [
  TreatmentStep(
    step: 1,
    title: 'Take Clear Reference Photos',
    description: 'Photograph both sides of the leaf, stems, and nearby leaves under natural lighting.',
    icon: 'camera_alt_outlined',
  ),
  TreatmentStep(
    step: 2,
    title: 'Ask for confirmation',
    description: 'Show both sides of the leaf to a local agricultural adviser.',
    icon: 'medical_services_outlined',
  ),
];

final _v4Prevention = [
  PreventionTip(
    title: 'Good Spacing',
    description: 'Maintain airflow around tomato plants so leaves dry quickly after watering or rain.',
    icon: 'air_rounded',
  ),
  PreventionTip(
    title: 'Keep Leaves Dry',
    description:
        'Water near the soil level and avoid unnecessary moisture on leaves.',
    icon: 'water_drop_outlined',
  ),
];

String? v4ReferenceSymptom(String resultName) =>
    _v4Reference[resultName.replaceFirst('Possible ', '')]?.$1;

String? v4ReferenceSource(String resultName) =>
    _v4Reference[resultName.replaceFirst('Possible ', '')]?.$2;

const _v4Reference = {
  'Late Blight': (
    'Irregular water-soaked patches can turn brown.',
    'University of Minnesota Extension',
  ),
  'Early Blight': (
    'Brown spots on older leaves may have concentric rings.',
    'University of Minnesota Extension',
  ),
  'Bacterial Spot': (
    'Small dark spots may become angular.',
    'University of Minnesota Extension',
  ),
  'Septoria Leaf Spot': (
    'Small round spots may have pale centers and dark margins.',
    'University of Minnesota Extension',
  ),
  'Leaf Mold': (
    'Pale upper-leaf spots may correspond to velvety growth underneath.',
    'University of Minnesota Extension',
  ),
  'Target Spot': (
    'Small dark leaf spots may enlarge into brown lesions.',
    'University of Florida IFAS Extension',
  ),
  'Tomato Yellow Leaf Curl Virus': (
    'Young leaves may curl upward and become yellow at the margins.',
    'UC Statewide Integrated Pest Management Program',
  ),
  'Tomato Mosaic Virus': (
    'Leaves may show light and dark green mottling.',
    'University of Minnesota Extension',
  ),
  'Spider Mites': (
    'Feeding may cause fine pale dots and sometimes webbing.',
    'University of Connecticut Integrated Pest Management',
  ),
};

DiseaseDetails _v4Details(ScanResult scan) => DiseaseDetails(
  overview: v4ReferenceSymptom(scan.diseaseName) ?? scan.description,
  pathogen: 'Not determined',
  optimalTemperature: 'Not determined',
  humidity: 'Not determined',
  spreadMechanism: 'Not determined',
);

List<TreatmentStep> _treatmentsFor(String status) {
  if (!['healthy', 'diseased'].contains(status.toLowerCase())) {
    return [
      TreatmentStep(
        step: 1,
        title: 'Request Expert Identification',
        description: 'Other Tomato Conditions is not a specific disease. Seek an agronomist assessment before treatment.',
        icon: 'medical_services_outlined',
      ),
      TreatmentStep(
        step: 2,
        title: 'Take Clear Reference Photos',
        description: 'Photograph both sides of the leaf, stems, and nearby leaves under natural lighting.',
        icon: 'camera_alt_outlined',
      ),
      TreatmentStep(
        step: 3,
        title: 'Avoid Guessing Treatments',
        description: 'Do not apply Late Blight-specific products based on a review-needed result.',
        icon: 'shield_outlined',
      ),
    ];
  }
  final isHealthy = status.toLowerCase() == 'healthy';
  if (isHealthy) {
    return [
      TreatmentStep(
        step: 1,
        title: 'Continue Monitoring',
        description: 'Check tomato leaves regularly, especially after rain or humid weather.',
        icon: 'visibility_outlined',
      ),
      TreatmentStep(
        step: 2,
        title: 'Keep Leaves Dry',
        description: 'Water near the soil level and avoid unnecessary moisture on leaves.',
        icon: 'water_drop_outlined',
      ),
      TreatmentStep(
        step: 3,
        title: 'Maintain Airflow',
        description: 'Keep proper spacing between tomato plants to reduce humidity buildup.',
        icon: 'air_rounded',
      ),
    ];
  }

  return [
    TreatmentStep(
      step: 1,
      title: 'Ask for confirmation',
      description: 'Show this leaf and nearby plants to a local agricultural adviser before removing plants or choosing a treatment.',
      icon: 'content_cut_rounded',
    ),
    TreatmentStep(
      step: 2,
      title: 'Reduce Leaf Moisture',
      description: 'Avoid overhead watering. Late Blight spreads faster in wet and humid conditions.',
      icon: 'water_drop_outlined',
    ),
    TreatmentStep(
      step: 3,
      title: 'Discuss local control options',
      description: 'If an adviser confirms late blight, ask which controls are approved locally and follow the product label.',
      icon: 'medical_services_outlined',
    ),
  ];
}

List<PreventionTip> _preventionFor() => [
  PreventionTip(
    title: 'Good Spacing',
    description: 'Maintain airflow around tomato plants so leaves dry quickly after watering or rain.',
    icon: 'air_rounded',
  ),
  PreventionTip(
    title: 'Clean Field Hygiene',
    description:
        'Remove infected plant debris and disinfect tools after pruning.',
    icon: 'cleaning_services_outlined',
  ),
  PreventionTip(
    title: 'Re-scan Early',
    description: 'Scan again if water-soaked brown patches, white mold, or stem lesions appear.',
    icon: 'qr_code_scanner_rounded',
  ),
];

DiseaseDetails _detailsFor(String status) {
  if (!['healthy', 'diseased'].contains(status.toLowerCase())) {
    return DiseaseDetails(
      overview: 'This scan requires review. Other Tomato Conditions is a broad category, not a Late Blight diagnosis. Non-tomato images may also be misclassified.',
      pathogen: 'Not determined',
      optimalTemperature: 'Not determined',
      humidity: 'Not determined',
      spreadMechanism: 'Not determined',
    );
  }
  final isHealthy = status.toLowerCase() == 'healthy';
  if (isHealthy) {
    return DiseaseDetails(
      overview: 'No clear Tomato Late Blight pattern was detected in this image. Continue preventive monitoring.',
      pathogen: 'Not detected',
      optimalTemperature: 'Monitor after cool/wet weather',
      humidity: 'Keep foliage dry',
      spreadMechanism: 'N/A',
    );
  }

  return DiseaseDetails(
    overview: 'Tomato Late Blight can spread quickly in cool, wet, and humid weather and may affect leaves, stems, and fruit.',
    pathogen: 'Phytophthora infestans',
    optimalTemperature: '10°C - 24°C',
    humidity: 'High humidity / wet leaves',
    spreadMechanism: 'Wind, rain splash, infected debris',
  );
}
