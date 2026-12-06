import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:blightscan/core/services/image_quality_classifier.dart';

import 'package:blightscan/core/config/app_config.dart';
import 'package:blightscan/core/services/ml_disease_detection_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('export labels, model output order and metadata agree', () async {
    final metadata = jsonDecode(
      await rootBundle.loadString('assets/models/flutter_model_metadata.json'),
    );
    final labels = (await rootBundle.loadString(AppConfig.mlLabelsAssetPath))
        .trim()
        .split(RegExp(r'\r?\n'));
    final scores = MLDiseaseDetectionService.classifyScores([.2, .5, .3], .6);
    expect(labels, scores.allPredictions.map((p) => p.label).toList());
    expect(metadata['classes'], labels);
    expect(metadata['input_shape'], [1, 224, 224, 3]);
    expect(metadata['output_shape'], [1, 3]);
    expect(metadata['model_version'], 'V3_internal_demo');
  });
  test(
    'pixel gate rejects clipped or tiny images and accepts usable leaf colours',
    () {
      final gate = ImageQualityClassifier();
      for (final (r, g, b, side, ok) in [
        (0, 0, 0, 96, false),
        (255, 255, 255, 96, false),
        (90, 110, 70, 8, false),
        (55, 110, 40, 96, true),
        (160, 110, 40, 96, true),
        (210, 200, 120, 96, true),
      ]) {
        final image = img.Image(width: side, height: side);
        img.fill(image, color: img.ColorRgb8(r, g, b));
        final sample = measurePhoto(img.encodePng(image));
        expect(gate.assess(sample).any((m) => m.status.name == 'failed'), !ok);
      }
    },
  );
  test('V3 asset & non-demo model contract', () {
    expect(
      AppConfig.mlModelAssetPath,
      'assets/models/blightscan_v3_demo_float32.tflite',
    );
    expect(AppConfig.mlLabelsAssetPath, 'assets/models/labels.txt');
    expect(AppConfig.usesFallbackModel, isFalse);
    expect(AppConfig.mlInputImageSize, 224);
  });

  test('three labels, provisional review boundary, and invalid scores', () {
    const classify = MLDiseaseDetectionService.classifyScores;
    expect(classify([.8, .1, .1], .6).diseaseType, 'Healthy');
    expect(classify([.1, .8, .1], .6).diseaseType, 'Late Blight');
    expect(classify([.2, .2, .6], .6).diseaseType, 'Other Tomato Conditions');
    expect(classify([.34, .33, .33], .6).diseaseType, 'Uncertain Result');
    expect(() => classify([double.nan, .3, .7], .6), throwsStateError);
    expect(() => classify([0, 0, 0], .6), throwsStateError);
  });
  test('corrupt photo is rejected', () {
    expect(() => prepareTomatoModelInput(Uint8List(40)), throwsFormatException);
  });
  test('preprocessing preserves RGB 0..255 and black letterbox', () {
    final image = img.Image(width: 4, height: 2, numChannels: 3);
    img.fill(image, color: img.ColorRgb8(220, 100, 40));
    final bytes = Uint8List.fromList(img.encodePng(image));
    final input = prepareTomatoModelInput(bytes);
    expect(input.length, 1 * 224 * 224 * 3);
    // Height 2 / width 4 -> resized to 224x112, centered vertically.
    const topLeft = 0;
    expect(input[topLeft], 0); // black padding, not white
    const mid = (112 * 224 + 112) * 3;
    expect(input[mid], closeTo(220, 1));
    expect(input[mid + 1], closeTo(100, 1));
    expect(input[mid + 2], closeTo(40, 1));
  });
}
