import 'dart:typed_data';

import 'package:blightscan/core/data_sources/scan_history_local_data_source.dart';
import 'package:blightscan/core/repositories/plant_disease_repository.dart';
import 'package:blightscan/core/services/image_quality_classifier.dart';
import 'package:blightscan/core/services/ml_disease_detection_service.dart';
import 'package:blightscan/features/history/domain/models/scan_history_record.dart';
import 'package:blightscan/features/scan/domain/models/scan_result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

// A test double only; production uses NativeTomatoModel and never this class.
class _RecordingModel implements TomatoModel {
  final inputs = <Float32List>[];
  @override
  Future<List<double>> predict(Float32List input) async {
    inputs.add(Float32List.fromList(input));
    return inputs.length == 1 ? [.8, .1, .1] : [.1, .8, .1];
  }

  @override
  Future<void> close() async {}
}

Uint8List _photo(int red, int green, int blue) {
  final image = img.Image(width: 96, height: 96);
  img.fill(image, color: img.ColorRgb8(red, green, blue));
  return img.encodePng(image);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('invalid repository input never reaches the model', () async {
    final service = MLDiseaseDetectionService();
    await service.dispose();
    var loads = 0;
    service.loadModel = () async {
      loads++;
      throw StateError('must not load');
    };
    addTearDown(() async {
      await service.dispose();
      service.loadModel = null;
    });
    for (final photo in [
      _photo(0, 0, 0),
      _photo(255, 255, 255),
      Uint8List(16),
    ]) {
      final result = await PlantDiseaseRepository().analyzeImage(photo);
      expect(result.success, isFalse);
      expect(result.prediction, isNull);
    }
    expect(loads, 0);
  });

  test(
    'fresh photos produce distinct tensors and trigger new inference',
    () async {
      final service = MLDiseaseDetectionService();
      await service.dispose();
      final model = _RecordingModel();
      service.loadModel = () async => model;
      addTearDown(() async {
        await service.dispose();
        service.loadModel = null;
      });
      final first = await service.predictFromImage(_photo(45, 120, 30));
      final second = await service.predictFromImage(_photo(170, 90, 35));
      expect(model.inputs.length, 2);
      expect(model.inputs[0][0], 45);
      expect(model.inputs[1][0], 170);
      expect(first.diseaseType, 'Healthy');
      expect(second.diseaseType, 'Late Blight');
    },
  );

  test('optional suitability gate is off by default and fails closed if enabled without model', () async {
    final photo = _photo(70, 120, 35);
    final defaultResult = await ImageQualityClassifier().classify(
      photo,
      fileName: 'leaf.png',
    );
    final enabledResult = await ImageQualityClassifier(
      enableSuitabilityCheck: true,
    ).classify(photo, fileName: 'leaf.png');
    expect(defaultResult.isAcceptable, isTrue);
    expect(enabledResult.isAcceptable, isFalse);
  });

  test(
    'History merge preserves actual scores and measured brightness',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = ScanHistoryLocalDataSource();
      final local = ScanHistoryRecord.fromLocalJson({
        'id': 'scan-1',
        'userId': 'guest',
        'imagePath': '/local/leaf.png',
        'synced': true,
        'modelScores': {
          'Healthy': .8,
          'Late Blight': .1,
          'Other Tomato Conditions': .1,
        },
        'photoQuality': {'brightness': 97.5},
      });
      await store.saveScan('guest', local);
      final remote = ScanHistoryRecord.fromLocalJson({
        'id': local.id,
        'userId': local.userId,
        'imageUrl': 'https://example.com/leaf.png',
      });
      final merged = (await store.mergeRemote('guest', [remote])).single;
      final reopened = (await store.getScans('guest')).single.toScanResult();
      expect(merged.imagePath, local.imagePath);
      expect(reopened.modelScores, local.modelScores);
      expect(reopened.photoQuality, local.photoQuality);
      expect(
        ScanResult.fromJson(reopened.toJson()).photoQuality,
        local.photoQuality,
      );
      expect(
        reopened.copyWith(imagePath: 'another.png').modelScores,
        local.modelScores,
      );
    },
  );
}
