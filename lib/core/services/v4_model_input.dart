import 'dart:math' as math;
import 'dart:typed_data';

import 'tomato_model_input.dart';

const _size = 224;
const _padding = 127.0;

/// Separable Lanczos-3 with antialiasing for downsampling. Each pass clips
/// and rounds to 8-bit RGB before copying the centered image into NHWC FP32.
Float32List prepareV4ModelInput(Uint8List bytes) {
  final image = decodeTomatoPhoto(bytes);
  final longest = math.max(image.width, image.height);
  final width = _containedSide(image.width, longest);
  final height = _containedSide(image.height, longest);
  final left = (_size - width) ~/ 2;
  final top = (_size - height) ~/ 2;
  final horizontalKernels = _lanczosWeights(image.width, width);
  final verticalKernels = _lanczosWeights(image.height, height);
  final horizontal = Uint8List(image.height * width * 3);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < width; x++) {
      final (first, weights) = horizontalKernels[x];
      var red = 0.0, green = 0.0, blue = 0.0;
      final pixel = image.getPixel(first, y);
      for (var i = 0; i < weights.length; i++) {
        pixel.setPosition(first + i, y);
        final weight = weights[i];
        red += pixel.r * weight;
        green += pixel.g * weight;
        blue += pixel.b * weight;
      }
      final offset = (y * width + x) * 3;
      horizontal[offset] = red.round().clamp(0, 255);
      horizontal[offset + 1] = green.round().clamp(0, 255);
      horizontal[offset + 2] = blue.round().clamp(0, 255);
    }
  }
  final input = Float32List(_size * _size * 3)
    ..fillRange(0, _size * _size * 3, _padding);
  for (var y = 0; y < height; y++) {
    final (first, weights) = verticalKernels[y];
    for (var x = 0; x < width * 3; x++) {
      var value = 0.0;
      for (var i = 0; i < weights.length; i++) {
        value += horizontal[(first + i) * width * 3 + x] * weights[i];
      }
      input[((top + y) * _size + left) * 3 + x] = value
          .round()
          .clamp(0, 255)
          .toDouble();
    }
  }
  return input;
}

int _containedSide(int side, int longest) {
  final scaled = side * _size;
  final whole = scaled ~/ longest;
  final remainder = 2 * (scaled % longest);
  // Pillow's contain rounding uses nearest even at an exact half.
  return (whole +
          (remainder > longest || (remainder == longest && whole.isOdd)
              ? 1
              : 0))
      .clamp(1, _size);
}

List<(int, List<double>)> _lanczosWeights(int source, int target) {
  if (source == target) {
    return List.generate(target, (index) => (index, const [1.0]));
  }
  final scale = source / target;
  final filterScale = math.max(1.0, scale);
  final support = 3 * filterScale;
  return List.generate(target, (index) {
    final center = (index + .5) * scale;
    final first = math.max(0, (center - support + .5).toInt());
    final limit = math.min(source, (center + support + .5).toInt());
    final weights = List.generate(limit - first, (offset) {
      final distance = (first + offset + .5 - center) / filterScale;
      return distance.abs() >= 3 ? 0.0 : _sinc(distance) * _sinc(distance / 3);
    });
    final sum = weights.reduce((a, b) => a + b);
    return (first, [for (final weight in weights) weight / sum]);
  });
}

double _sinc(double value) {
  if (value == 0) return 1;
  final radians = math.pi * value;
  return math.sin(radians) / radians;
}
