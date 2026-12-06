import 'dart:async';
import 'dart:typed_data';

import 'package:blightscan/features/result/domain/models/scan_guidance.dart';
import 'package:blightscan/features/scan/domain/models/scan_result.dart';
import 'package:blightscan/core/data_sources/scan_history_local_data_source.dart';
import 'package:blightscan/core/services/ml_disease_detection_service.dart';
import 'package:blightscan/features/history/domain/models/scan_history_record.dart';
import 'package:blightscan/features/result/presentation/screens/result_screen.dart';
import 'package:blightscan/features/result/presentation/screens/treatment_plan_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HeldPrediction implements TomatoModel {
  final started = Completer<void>();
  final result = Completer<List<double>>();
  bool closed = false;
  @override
  Future<List<double>> predict(Float32List input) {
    started.complete();
    return result.future;
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('guidance follows healthy, suspected blight, and review results', () {
    for (final status in ['healthy', 'diseased', 'review', 'unknown']) {
      final scan = ScanResult(
        imagePath: '',
        diseaseName: status,
        cropName: 'Tomato',
        confidenceScore: .8,
        severity: '',
        status: status,
        description: '',
      );
      final guidance = guidanceForScan(scan);
      expect(
        guidance.treatments.first.title,
        status == 'healthy'
            ? 'Continue Monitoring'
            : status == 'diseased'
            ? 'Ask for confirmation'
            : 'Request Expert Identification',
      );
    }
  });
  test('real bundled model has a TFLite header', () async {
    final bytes = await rootBundle.load(
      'assets/models/blightscan_v3_demo_float32.tflite',
    );
    expect(bytes.lengthInBytes, 3909764);
    expect(
      String.fromCharCodes(
        bytes.buffer.asUint8List(bytes.offsetInBytes + 4, 4),
      ),
      'TFL3',
    );
  });
  test('failure to load can be retried, repeated submissions are rejected, closing waits', () async {
    final service = MLDiseaseDetectionService();
    service.loadModel = () async => throw StateError('missing model');
    await expectLater(service.initialize(), throwsStateError);
    final model = _HeldPrediction();
    service.loadModel = () async => model;
    final photo = img.encodePng(img.Image(width: 2, height: 2));
    final first = service.predictFromImage(photo);
    await model.started.future;
    await expectLater(service.predictFromImage(photo), throwsStateError);
    final close = service.dispose();
    expect(model.closed, isFalse);
    model.result.complete([0.1, 0.2, 0.7]);
    expect((await first).diseaseType, 'Other Tomato Conditions');
    await close;
    expect(model.closed, isTrue);
    service.loadModel = null;
  });
  test(
    'concurrent local saves survive reopening and stay in the owner history',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = ScanHistoryLocalDataSource();
      final records = List.generate(
        3,
        (i) => ScanHistoryRecord.fromLocalJson({
          'id': 'scan-$i',
          'userId': 'guest',
          'status': 'review',
          'modelVersion': 'tomato_model_b_float32',
          'synced': false,
        }),
      );
      await Future.wait(records.map((r) => store.saveScan('guest', r)));
      final reopened = ScanHistoryLocalDataSource();
      final rows = await reopened.getScans('guest');
      expect(rows.map((r) => r.id), unorderedEquals(records.map((r) => r.id)));
      expect(
        rows.every(
          (r) => !r.synced && r.modelVersion == 'tomato_model_b_float32',
        ),
        isTrue,
      );
      expect(await reopened.getScans('another-user'), isEmpty);
    },
  );
  testWidgets('result and treatment routes without a scan offer recovery', (
    tester,
  ) async {
    for (final screen in [const ResultScreen(), const TreatmentPlanScreen()]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      expect(find.text('Start a leaf scan'), findsOneWidget);
      expect(find.text('Tomato Late Blight'), findsNothing);
    }
  });
}
