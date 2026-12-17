import 'dart:isolate';
import 'dart:typed_data';


import 'package:image/image.dart' as img;


abstract class BackgroundRemover {
  Future<Uint8List> remove(Uint8List photo);
}

class ColorBackgroundRemover implements BackgroundRemover {
  const ColorBackgroundRemover({this.tolerance = 48, this.maxSide = 800});

  final int tolerance;
  final int maxSide;

  @override
  Future<Uint8List> remove(Uint8List photo) {
    final tol = tolerance;
    final side = maxSide;
    return Isolate.run(() => _process(photo, tol, side));
  }
}

Uint8List _process(Uint8List bytes, int tolerance, int maxSide) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Не удалось прочитать фото');
  }
  var src = img.bakeOrientation(decoded);
  if (src.width > maxSide || src.height > maxSide) {
    src = src.width >= src.height
        ? img.copyResize(src, width: maxSide)
        : img.copyResize(src, height: maxSide);
  }
  final w = src.width;
  final h = src.height;

  final rs = <int>[], gs = <int>[], bs = <int>[];
  void sample(int x, int y) {
    final p = src.getPixel(x, y);
    rs.add(p.r.toInt());
    gs.add(p.g.toInt());
    bs.add(p.b.toInt());
  }

  for (var x = 0; x < w; x++) {
    sample(x, 0);
    sample(x, h - 1);
  }
  for (var y = 0; y < h; y++) {
    sample(0, y);
    sample(w - 1, y);
  }
  int median(List<int> v) => (v..sort())[v.length ~/ 2];
  final bgR = median(rs), bgG = median(gs), bgB = median(bs);

  final tolSq = tolerance * tolerance;
  bool looksLikeBackground(int x, int y) {
    final p = src.getPixel(x, y);
    final dr = p.r.toInt() - bgR;
    final dg = p.g.toInt() - bgG;
    final db = p.b.toInt() - bgB;
    return dr * dr + dg * dg + db * db <= tolSq;
  }

  final isBg = Uint8List(w * h);
  final stack = <int>[];
  void seed(int x, int y) {
    final i = y * w + x;
    if (isBg[i] == 0 && looksLikeBackground(x, y)) {
      isBg[i] = 1;
      stack.add(i);
    }
  }

  for (var x = 0; x < w; x++) {
    seed(x, 0);
    seed(x, h - 1);
  }
  for (var y = 0; y < h; y++) {
    seed(0, y);
    seed(w - 1, y);
  }
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    final x = i % w, y = i ~/ w;
    if (x > 0) seed(x - 1, y);
    if (x < w - 1) seed(x + 1, y);
    if (y > 0) seed(x, y - 1);
    if (y < h - 1) seed(x, y + 1);
  }

  final fg = Uint8List(w * h);
  var minX = w, minY = h, maxX = -1, maxY = -1;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      if (isBg[i] == 1) continue;
      final edge = x == 0 ||
          y == 0 ||
          x == w - 1 ||
          y == h - 1 ||
          isBg[i - 1] == 1 ||
          isBg[i + 1] == 1 ||
          isBg[i - w] == 1 ||
          isBg[i + w] == 1;
      if (edge) continue;
      fg[i] = 1;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }
  if (maxX < 0) {
    throw StateError('Не удалось выделить вещь: фон слишком похож на неё');
  }

  final out = img.Image(
    width: maxX - minX + 1,
    height: maxY - minY + 1,
    numChannels: 4,
  );
  for (var y = minY; y <= maxY; y++) {
    for (var x = minX; x <= maxX; x++) {
      if (fg[y * w + x] == 0) continue;
      final p = src.getPixel(x, y);
      out.setPixelRgba(
        x - minX,
        y - minY,
        p.r.toInt(),
        p.g.toInt(),
        p.b.toInt(),
        255,
      );
    }
  }
  return Uint8List.fromList(img.encodePng(out));
}