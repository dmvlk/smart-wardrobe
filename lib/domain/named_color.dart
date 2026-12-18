import 'color_math.dart';

enum ColorTone { neutral, earthy, vivid }

enum NamedColor {
  black('Чёрный', 0x1A1A1A, ColorTone.neutral),
  white('Белый', 0xF2F2EE, ColorTone.neutral),
  gray('Серый', 0x858585, ColorTone.neutral),
  beige('Бежевый', 0xD8C7A3, ColorTone.neutral),
  navy('Тёмно-синий', 0x1F2A44, ColorTone.neutral),
  lightBlue('Голубой', 0x8FB1D4, ColorTone.neutral),
  brown('Коричневый', 0x7A5230, ColorTone.earthy),
  khaki('Хаки', 0x9A9F78, ColorTone.earthy),
  burgundy('Бордовый', 0x6E1423, ColorTone.earthy),
  blue('Синий', 0x2F5DA8, ColorTone.vivid),
  red('Красный', 0xC62828, ColorTone.vivid),
  pink('Розовый', 0xE88AA6, ColorTone.vivid),
  orange('Оранжевый', 0xE67E22, ColorTone.vivid),
  yellow('Жёлтый', 0xE8C547, ColorTone.vivid),
  green('Зелёный', 0x2E8B57, ColorTone.vivid),
  purple('Фиолетовый', 0x6A3D9A, ColorTone.vivid);

  const NamedColor(this.title, this.rgb, this.tone);

  final String title;

  final int rgb;
  final ColorTone tone;

  int get _r => (rgb >> 16) & 0xFF;
  int get _g => (rgb >> 8) & 0xFF;
  int get _b => rgb & 0xFF;

  Lab get lab => _labs[this]!;

  double get hue => hueOfRgb(_r, _g, _b);

  bool get isLight => lab.l > 60;

  static NamedColor nearest(Lab lab) {
    var best = NamedColor.values.first;
    var bestDist = double.infinity;
    for (final c in NamedColor.values) {
      final d = labDistanceSq(lab, c.lab);
      if (d < bestDist) {
        bestDist = d;
        best = c;
      }
    }
    return best;
  }

  static NamedColor? fromName(String? name) {
    if (name == null) return null;
    for (final c in NamedColor.values) {
      if (c.name == name) return c;
    }
    return null;
  }
}

final Map<NamedColor, Lab> _labs = {
  for (final c in NamedColor.values)
    c: rgbToLab((c.rgb >> 16) & 0xFF, (c.rgb >> 8) & 0xFF, c.rgb & 0xFF),
};