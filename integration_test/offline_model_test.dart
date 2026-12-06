import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:blightscan/core/services/ml_disease_detection_service.dart';
import 'package:blightscan/core/services/native_tomato_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const fixtures = String.fromEnvironment('V3_PARITY');
  if (fixtures.isNotEmpty) {
    testWidgets('V3 agrees with reference on three identical PNG files', (
      _,
    ) async {
      final model = MLDiseaseDetectionService()
        ..loadModel = NativeTomatoModel.load;
      addTearDown(model.dispose);
      final cases = jsonDecode(fixtures) as List;
      expect(cases.length, 3);
      for (final item in cases) {
        final result = await model.predictFromImage(
          base64Decode(item['png'] as String),
        );
        final actual = result.allPredictions.map((p) => p.confidence).toList();
        final expected = (item['scores'] as List).cast<num>();
        expect(expected.length, 3);
        final delta = [
          for (var i = 0; i < 3; i++) (actual[i] - expected[i]).abs(),
        ];
        debugPrint(
          'V3 parity ${item["sha256"]} reference=$expected flutter=$actual abs=$delta',
        );
        expect(delta, everyElement(lessThanOrEqualTo(0.0001)));
      }
    });
  }
  testWidgets(
    'packaged native model gives repeatable three-class scores offline',
    (tester) async {
      final service = MLDiseaseDetectionService()
        ..loadModel = NativeTomatoModel.load;
      addTearDown(service.dispose);
      final image = img.Image(width: 180, height: 120);
      img.fill(image, color: img.ColorRgb8(20, 150, 60));
      final photo = img.encodePng(image);
      final first = await service.predictFromImage(photo);
      final second = await service.predictFromImage(photo);
      final scores = first.allPredictions.map((p) => p.confidence).toList();
      expect(scores.length, 3);
      expect(scores.reduce((a, b) => a + b), closeTo(1, 0.0001));
      const expected = String.fromEnvironment('EXPECTED_MODEL_SCORES');
      if (expected.isNotEmpty) {
        final reference = expected.split(',').map(double.parse).toList();
        expect(reference.length, 3);
        for (var i = 0; i < 3; i++) {
          expect(scores[i], closeTo(reference[i], 0.0001));
        }
      }
      for (var i = 0; i < 3; i++) {
        expect(second.allPredictions[i].confidence, closeTo(scores[i], 0.0001));
      }
    },
  );
}
