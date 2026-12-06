import 'dart:convert';

import 'package:blightscan/core/services/image_quality_classifier.dart';
import 'package:blightscan/core/services/image_quality_config.dart';
import 'package:blightscan/core/services/tomato_model_input.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final checker = ImageQualityClassifier(
    config: ImageQualityConfig.plantAnalysis,
  );

  test('single-frame gallery WebP decodes to its original RGB values', () {
    final rgb = prepareTomatoModelInput(
      base64Decode('UklGRh4AAABXRUJQVlA4TBEAAAAvAkAAAAfQs0a0p/+BiOh/AAA='),
    );
    const center = (224 * 112 + 112) * 3;
    expect(rgb.sublist(center, center + 3), [17, 103, 61]);
  });

  test('gallery landscape stays 3:2 inside the model tensor', () {
    final photo = img.Image(width: 1536, height: 1024);
    img.fill(photo, color: img.ColorRgb8(40, 190, 86));
    final rgb = prepareTomatoModelInput(img.encodePng(photo));
    final greenRows = [
      for (int y = 0; y < 224; y++)
        if (rgb[(y * 224 + 112) * 3 + 1] == 190) y,
    ];
    expect(greenRows, orderedEquals(List.generate(149, (i) => 37 + i)));
  });

  test(
    'small readable gallery photo can continue, with its actual dimensions',
    () async {
      final photo = img.Image(width: 200, height: 180);
      img.fill(photo, color: img.ColorRgb8(80, 155, 80));
      final result = await checker.classify(
        img.encodePng(photo),
        fileName: 'leaf.png',
      );
      expect(result.isAcceptable, isTrue);
      expect(result.suggestions.single, contains('200 × 180'));
    },
  );

  test(
    'underexposure still blocks analysis and gives the lighting reason',
    () async {
      final photo = img.Image(width: 480, height: 640);
      final result = await checker.classify(
        img.encodePng(photo),
        fileName: 'dark.png',
      );
      expect(result.isAcceptable, isFalse);
      expect(result.suggestions, ['Improve lighting and avoid shadows']);
    },
  );
}
