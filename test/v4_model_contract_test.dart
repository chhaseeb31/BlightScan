import 'dart:convert';
import 'dart:typed_data';

import 'package:blightscan/core/services/image_quality_classifier.dart';
import 'package:blightscan/core/services/image_quality_config.dart';
import 'package:blightscan/core/services/v4_model_contract.dart';
import 'package:blightscan/core/services/v4_model_input.dart';
import 'package:blightscan/core/services/v4_scan_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'bundled V4 metadata and model bytes match the reviewed contracts',
    () async {
      final source = await rootBundle.loadString(
        '$v4AssetDirectory/v4_09_export_metadata.json',
      );
      expect(() => V4ModelContract.validateMetadata(source), returnsNormally);
      for (final contract in [V4ModelContract.gate, V4ModelContract.disease]) {
        final bytes = await contract.loadVerifiedBytes();
        final graph = _Flatbuffer(bytes);
        expect(graph.input.$1, [1, 224, 224, 3]);
        expect(graph.input.$2, 0);
        expect(graph.output.$1, [1, contract.labels.length]);
        expect(graph.output.$2, 0);
      }

      final metadata = jsonDecode(source) as Map;
      final labels = metadata['models']['B_10_CLASS_DISEASE']['labels'] as List;
      labels[0] = 'Late Blight';
      expect(
        () => V4ModelContract.validateMetadata(jsonEncode(metadata)),
        throwsStateError,
      );
    },
  );

  test('gate boundaries distinguish accept, uncertainty and retake', () {
    expect(V4ScanService.decideGate([.25, .75]), TomatoGateDecision.accept);
    expect(V4ScanService.decideGate([.26, .74]), TomatoGateDecision.uncertain);
    expect(V4ScanService.decideGate([.74, .26]), TomatoGateDecision.uncertain);
    expect(V4ScanService.decideGate([.75, .25]), TomatoGateDecision.retake);
    expect(() => V4ScanService.decideGate([double.nan, .9]), throwsStateError);
    expect(() => V4ScanService.decideGate([.3, .4]), throwsStateError);
  });

  test(
    'disease indices map to actual score position and preserve uncertainty',
    () {
      for (var i = 0; i < 10; i++) {
        final scores = List.filled(10, .02)..[i] = .82;
        final predicted = V4ScanService.classifyDisease(scores);
        expect(predicted.diseaseType, V4ModelContract.disease.labels[i]);
        expect(
          predicted.allPredictions.map((value) => value.confidence),
          scores,
        );
      }
      final uncertain = V4ScanService.classifyDisease(List.filled(10, .1));
      expect(uncertain.diseaseType, 'Uncertain Result');
      expect(uncertain.allPredictions.length, 10);
      expect(() => V4ScanService.classifyDisease([1]), throwsStateError);
    },
  );

  for (final (width, height, left, top, right, bottom) in [
    (60, 40, 0, 37, 224, 186),
    (40, 60, 37, 0, 186, 224),
    (40, 40, 0, 0, 224, 224),
  ]) {
    test('$width x $height contains and centers RGB without normalization', () {
      final photo = img.Image(width: width, height: height);
      img.fill(photo, color: img.ColorRgb8(255, 74, 0));

      final input = prepareV4ModelInput(img.encodePng(photo));
      expect(input.length, 224 * 224 * 3);
      var mismatches = 0;
      for (var y = 0; y < 224; y++) {
        for (var x = 0; x < 224; x++) {
          final index = (y * 224 + x) * 3;
          final inside = x >= left && x < right && y >= top && y < bottom;
          final (r, g, b) = inside ? (255, 74, 0) : (127, 127, 127);
          if (input[index] != r ||
              input[index + 1] != g ||
              input[index + 2] != b) {
            mismatches++;
          }
        }
      }
      expect(mismatches, 0);
    });
  }

  test('orientation 6 rotates JPEG before contain sizing', () {
    final photo = img.Image(width: 64, height: 32);
    img.fill(photo, color: img.ColorRgb8(205, 45, 16));
    photo.exif.imageIfd.orientation = 6;
    final tensor = prepareV4ModelInput(img.encodeJpg(photo));
    expect(tensor.sublist(0, 3), [127, 127, 127]);
    expect(tensor[((223 * 224 + 112) * 3)], greaterThan(190));
  });

  test('quality blocks black, white, uniform and invalid images', () async {
    final quality = ImageQualityClassifier(
      config: ImageQualityConfig.plantAnalysis,
      checkLowInformation: true,
    );
    for (final channel in [0, 90, 255]) {
      final photo = img.Image(width: 224, height: 224);
      img.fill(photo, color: img.ColorRgb8(channel, channel, channel));
      final result = await quality.classify(
        img.encodePng(photo),
        fileName: 'photo.png',
      );
      expect(result.isAcceptable, isFalse);
    }
    final corrupt = Uint8List.fromList([255, 216, 255, 10, 10, 10, 10, 10]);
    expect(
      (await quality.classify(corrupt, fileName: 'photo.jpg')).isAcceptable,
      isFalse,
    );
    final textured = img.Image(width: 224, height: 224);
    for (final p in textured) {
      p.setRgb(35 + p.x % 17, 28 + p.y % 11, 19);
    }
    expect(
      (await quality.classify(
        img.encodePng(textured),
        fileName: 'photo.png',
      )).isAcceptable,
      isTrue,
    );
  });
}

// Read the exported first subgraph's public tensor descriptors directly.
// This test does not require a LiteRT native library on the Flutter host.
class _Flatbuffer {
  final ByteData data;
  _Flatbuffer(Uint8List bytes) : data = ByteData.sublistView(bytes);

  int _uint(int offset) => data.getUint32(offset, Endian.little);

  int? _field(int table, int index) {
    final vtable = table - data.getInt32(table, Endian.little);
    final slot = 4 + index * 2;
    if (slot >= data.getUint16(vtable, Endian.little)) return null;
    final offset = data.getUint16(vtable + slot, Endian.little);
    return offset == 0 ? null : table + offset;
  }

  List<int> _vector(int table, int index) {
    final field = _field(table, index)!;
    final vector = field + _uint(field);
    return List.generate(_uint(vector), (i) => vector + 4 + i * 4);
  }

  (List<int>, int) _descriptor(int slot) {
    final graphEntry = _vector(_uint(0), 2).single;
    final graph = graphEntry + _uint(graphEntry);
    final tensorEntry = _vector(graph, 0)[_uint(_vector(graph, slot).single)];
    final tensor = tensorEntry + _uint(tensorEntry);
    final type = _field(tensor, 1);
    return (
      _vector(tensor, 0).map(_uint).toList(),
      type == null ? 0 : data.getUint8(type),
    );
  }

  (List<int>, int) get input => _descriptor(1);
  (List<int>, int) get output => _descriptor(2);
}
