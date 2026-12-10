import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:blightscan/core/services/native_tomato_model.dart';
import 'package:blightscan/core/services/v4_model_contract.dart';
import 'package:blightscan/core/services/v4_model_input.dart';
import 'package:blightscan/core/services/v4_scan_service.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('packaged V4 interpreters allocate and run both FP32 models', (
    _,
  ) async {
    final service = V4ScanService.instance;
    await service.initialize();
    addTearDown(service.dispose);
    for (final contract in [V4ModelContract.gate, V4ModelContract.disease]) {
      final model = await NativeTomatoModel.loadV4(contract);
      try {
        final tensor = Float32List(224 * 224 * 3)
          ..fillRange(0, 224 * 224 * 3, 127);
        final scores = await model.predict(tensor);
        expect(scores, hasLength(contract.labels.length));
        expect(scores, everyElement(inInclusiveRange(0, 1)));
        expect(scores.reduce((a, b) => a + b), closeTo(1, .001));
      } finally {
        await model.close();
      }
    }
  });

  testWidgets('three real photos: Python vs Flutter pixels and both scores', (
    _,
  ) async {
    final cases = jsonDecode(
      await rootBundle.loadString('$v4AssetDirectory/v4_parity_cases.json'),
    ) as List;
    expect(cases, hasLength(3));
    expect(cases.map((entry) => entry['sha256']).toSet(), hasLength(3));
    final gate = await NativeTomatoModel.loadV4(V4ModelContract.gate);
    addTearDown(gate.close);
    final disease = await NativeTomatoModel.loadV4(V4ModelContract.disease);
    addTearDown(disease.close);

    for (final fixture in cases) {
      final photo = base64Decode(fixture['photo'] as String);
      expect(computeModelHash(photo), fixture['sha256']);
      final referenceBytes = base64Decode(fixture['reference_rgb'] as String);
      final referenceInput = Float32List.fromList(
        referenceBytes.map((x) => x.toDouble()).toList(),
      );
      final input = prepareV4ModelInput(photo);
      expect(input.length, referenceInput.length);
      final (pixelMean, pixelMax, changed) = _deviations(input, referenceInput);
      debugPrint(
        '${fixture['case']} ${fixture['sha256']} pixel MAE=$pixelMean max=$pixelMax changed=$changed',
      );
      for (final (key, model, contract) in [
        ('gate', gate, V4ModelContract.gate),
        ('disease', disease, V4ModelContract.disease),
      ]) {
        final expected = (fixture['scores'][key] as List)
            .cast<num>()
            .map((n) => n.toDouble())
            .toList();
        final sameInput = await model.predict(referenceInput);
        final timer = Stopwatch()..start();
        final actual = await model.predict(input);
        timer.stop();
        final sameInputMax = _deviations(expected, sameInput).$2;
        final fullMax = _deviations(expected, actual).$2;
        debugPrint(
          '$key Python=$expected Flutter=$actual FlutterWithPythonPixels=$sameInput',
        );
        debugPrint(
          '$key tops=${_top(expected, contract)}/${_top(actual, contract)} '
          'same-input-max=$sameInputMax full-max=$fullMax ms=${timer.elapsedMilliseconds}',
        );
        expect(sameInputMax, lessThanOrEqualTo(.001));
        if (key == 'gate') {
          debugPrint('Actual gate: ${V4ScanService.decideGate(actual).name}');
        }
      }
    }
  }, skip: !const bool.fromEnvironment('BLIGHTSCAN_V4_PARITY'));
}

(double, double, int) _deviations(List<double> expected, List<double> actual) {
  expect(expected.length, actual.length);
  var sum = 0.0, maximum = 0.0;
  var changed = 0;
  for (var i = 0; i < expected.length; i++) {
    final delta = (expected[i] - actual[i]).abs();
    sum += delta;
    maximum = math.max(maximum, delta);
    if (delta != 0) changed++;
  }
  return (sum / expected.length, maximum, changed);
}

String _top(List<double> scores, V4ModelContract contract) =>
    contract.labels[scores.indexOf(scores.reduce(math.max))];
