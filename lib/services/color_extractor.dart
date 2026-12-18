import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../domain/dominant_color.dart';
import '../domain/named_color.dart';

abstract class ColorExtractor {
  Future<NamedColor> dominantColor(Uint8List cutoutPng);
}

class KMeansColorExtractor implements ColorExtractor {
  const KMeansColorExtractor();

  @override
  Future<NamedColor> dominantColor(Uint8List cutoutPng) =>
      Isolate.run(() => _extract(cutoutPng));
}

NamedColor _extract(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Не удалось прочитать картинку');
  }

  const maxSide = 64;
  var src = decoded;
  if (src.width > maxSide || src.height > maxSide) {
    src = src.width >= src.height
        ? img.copyResize(src, width: maxSide)
        : img.copyResize(src, height: maxSide);
  }

  final rgb = <int>[];
  for (var y = 0; y < src.height; y++) {
    for (var x = 0; x < src.width; x++) {
      final p = src.getPixel(x, y);
      if (p.a.toInt() < 200) continue; // прозрачный фон не учитываем
      rgb
        ..add(p.r.toInt())
        ..add(p.g.toInt())
        ..add(p.b.toInt());
    }
  }
  return dominantNamedColor(rgb);
}