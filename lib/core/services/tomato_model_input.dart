import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Half-pixel bilinear sampling with zero padding on an NHWC float32 canvas.
img.Image decodeTomatoPhoto(Uint8List bytes) {
  if (!ImagePreprocessor.isValidImage(bytes)) {
    throw const FormatException('Select a JPEG, PNG or WebP photo.');
  }
  final img.Decoder decoder = switch (bytes[0]) {
    255 => img.JpegDecoder(),
    137 => img.PngDecoder(),
    _ => img.WebPDecoder(),
  };
  final info = decoder.startDecode(bytes);
  if (info == null ||
      info.width < 1 ||
      info.height < 1 ||
      info.width > 10000 ||
      info.height > 10000 ||
      info.width * info.height > 16000000 ||
      decoder.numFrames() > 1) {
    throw const FormatException(
      'Select a single photo of 16 megapixels or less.',
    );
  }
  final decoded = decoder.decodeFrame(0);
  if (decoded == null) throw const FormatException('Unable to decode photo.');
  final oriented = img.bakeOrientation(decoded);
  final source = oriented.format == img.Format.uint8 && !oriented.hasPalette
      ? oriented
      : oriented.convert(format: img.Format.uint8, numChannels: 3);
  return source;
}

Float32List prepareTomatoModelInput(Uint8List bytes) {
  final source = decodeTomatoPhoto(bytes);
  const size = 224;
  final longest = source.width > source.height ? source.width : source.height;
  final w = (source.width * size ~/ longest).clamp(1, size);
  final h = (source.height * size ~/ longest).clamp(1, size);
  final left = (size * (longest - source.width)) ~/ (2 * longest);
  final top = (size * (longest - source.height)) ~/ (2 * longest);
  final input = Float32List(size * size * 3);
  for (var y = 0; y < h; y++) {
    final sy = ((y + 0.5) * source.height / h - 0.5).clamp(
      0.0,
      source.height - 1.0,
    );
    final y0 = sy.floor();
    final y1 = (y0 + 1).clamp(0, source.height - 1);
    for (var x = 0; x < w; x++) {
      final sx = ((x + 0.5) * source.width / w - 0.5).clamp(
        0.0,
        source.width - 1.0,
      );
      final x0 = sx.floor();
      final x1 = (x0 + 1).clamp(0, source.width - 1);
      final a = source.getPixel(x0, y0), b = source.getPixel(x1, y0);
      final c = source.getPixel(x0, y1), d = source.getPixel(x1, y1);
      final i = ((y + top) * size + x + left) * 3;
      double blend(num a, num b, num c, num d) {
        final upper = a + (b - a) * (sx - x0);
        final lower = c + (d - c) * (sx - x0);
        return upper + (lower - upper) * (sy - y0);
      }

      input[i] = blend(a.r, b.r, c.r, d.r);
      input[i + 1] = blend(a.g, b.g, c.g, d.g);
      input[i + 2] = blend(a.b, b.b, c.b, d.b);
    }
  }
  return input;
}

class ImagePreprocessor {
  static bool isValidImage(Uint8List bytes) {
    if (bytes.length < 8 || bytes.length > 16 * 1024 * 1024) return false;
    if (bytes.length >= 12 &&
        bytes[0] == 82 &&
        bytes[1] == 73 &&
        bytes[2] == 70 &&
        bytes[3] == 70 &&
        bytes[8] == 87 &&
        bytes[9] == 69 &&
        bytes[10] == 66 &&
        bytes[11] == 80) {
      return true;
    }
    const png = [137, 80, 78, 71, 13, 10, 26, 10];
    if (bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255) return true;
    for (var i = 0; i < png.length; i++) {
      if (bytes[i] != png[i]) return false;
    }
    return true;
  }
}
