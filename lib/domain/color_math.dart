import 'dart:math' as math;

class Lab {
  const Lab(this.l, this.a, this.b);

  final double l; // светлота
  final double a; // зелёный
  final double b; // синий
}

Lab rgbToLab(int r, int g, int b) {
  double linear(int c) {
    final v = c / 255.0;
    return v <= 0.04045
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  final rl = linear(r), gl = linear(g), bl = linear(b);
  final x = (0.4124564 * rl + 0.3575761 * gl + 0.1804375 * bl) / 0.95047;
  final y = 0.2126729 * rl + 0.7151522 * gl + 0.0721750 * bl;
  final z = (0.0193339 * rl + 0.1191920 * gl + 0.9503041 * bl) / 1.08883;

  double f(double t) =>
      t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;

  final fx = f(x), fy = f(y), fz = f(z);
  return Lab(116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
}

double labDistanceSq(Lab p, Lab q) {
  final dl = p.l - q.l, da = p.a - q.a, db = p.b - q.b;
  return dl * dl + da * da + db * db;
}

double hueOfRgb(int r, int g, int b) {
  final rf = r / 255, gf = g / 255, bf = b / 255;
  final maxC = math.max(rf, math.max(gf, bf));
  final minC = math.min(rf, math.min(gf, bf));
  final d = maxC - minC;
  if (d == 0) return 0;
  double h;
  if (maxC == rf) {
    h = ((gf - bf) / d) % 6;
  } else if (maxC == gf) {
    h = (bf - rf) / d + 2;
  } else {
    h = (rf - gf) / d + 4;
  }
  return (h * 60) % 360;
}

double hueDistance(double a, double b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}