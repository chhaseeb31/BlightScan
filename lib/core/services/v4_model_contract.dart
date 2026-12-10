import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const useExperimentalV4 = bool.fromEnvironment('BLIGHTSCAN_V4');
const v4AssetDirectory = 'assets/models/v4';
const v4InputShape = [1, 224, 224, 3];

class V4ModelContract {
  final String filename;
  final String sha256Hash;
  final List<String> labels;

  const V4ModelContract(this.filename, this.sha256Hash, this.labels);

  static const gate = V4ModelContract(
    'blightscan_v4_model_a_tomato_leaf_gate_fp32.tflite',
    'fcddd1831b503cbead77d23256014231984582b02aa9a372f048ec41772f76ed',
    ['NON_TOMATO_LEAF', 'TOMATO_LEAF'],
  );
  static const disease = V4ModelContract(
    'blightscan_v4_model_b_10class_disease_fp32.tflite',
    '5de1f6b2a46780fe81ede4cfec0cedc5f152e235d723cabb95fa72b91387f7e0',
    [
      'Healthy',
      'Late Blight',
      'Early Blight',
      'Bacterial Spot',
      'Septoria Leaf Spot',
      'Leaf Mold',
      'Target Spot',
      'Tomato Yellow Leaf Curl Virus',
      'Tomato Mosaic Virus',
      'Spider Mites',
    ],
  );

  static void validateMetadata(String source) {
    final metadata = jsonDecode(source) as Map<String, dynamic>;
    final preprocessing = metadata['preprocessing'] as Map<String, dynamic>;
    if (metadata['step'] != 'V4-09' ||
        !listEquals(preprocessing['input_shape'] as List, v4InputShape) ||
        preprocessing['dtype'] != 'float32' ||
        !listEquals(preprocessing['rgb_value_range'] as List, [0, 255]) ||
        preprocessing['external_normalization'] != 'NONE' ||
        preprocessing['exif_transpose'] != true ||
        preprocessing['mobilenetv3_include_preprocessing'] != true ||
        preprocessing['padding'] != 'center RGB(127,127,127)' ||
        preprocessing['resize'] != 'preserve aspect with contain/LANCZOS') {
      throw StateError('Unexpected V4 preprocessing metadata.');
    }
    const expected = {
      'gate_model': ('A_TOMATO_LEAF_GATE', gate),
      'disease_model': ('B_10_CLASS_DISEASE', disease),
    };
    final entries = metadata['models'] as Map<String, dynamic>;
    for (final entry in expected.entries) {
      final (key, contract) = entry.value;
      final model = entries[key];
      if (metadata[entry.key] != key ||
          model is! Map<String, dynamic> ||
          model['filename'] != contract.filename ||
          model['sha256'] != contract.sha256Hash ||
          !listEquals(model['labels'] as List, contract.labels)) {
        throw StateError('Unexpected V4 model metadata for $key.');
      }
    }
  }

  Future<Uint8List> loadVerifiedBytes() async {
    final asset = await rootBundle.load('$v4AssetDirectory/$filename');
    final bytes = Uint8List.sublistView(asset);
    if (await compute(computeModelHash, bytes) != sha256Hash) {
      throw StateError('V4 model checksum mismatch.');
    }
    return bytes;
  }
}

String computeModelHash(Uint8List bytes) => sha256.convert(bytes).toString();
