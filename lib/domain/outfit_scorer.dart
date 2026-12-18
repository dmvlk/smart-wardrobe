import 'color_math.dart';
import 'named_color.dart';
import 'outfit.dart';

class ColorAssessment {
  const ColorAssessment(this.score, this.reason);

  final double score;
  final String reason;
}

class _BadPair {
  const _BadPair(this.a, this.b, this.penalty, this.note);

  final NamedColor a;
  final NamedColor b;
  final double penalty;
  final String note;
}

class OutfitScorer {
  const OutfitScorer();

  static const double neutralOnly = 2.0;
  static const double oneAccent = 3.0;
  static const double oneColorEverywhere = 1.5;
  static const double analogousPair = 2.0;
  static const double complementaryPair = 1.0;
  static const double clashingPair = -2.0;
  static const double perExtraVivid = -3.0;
  static const double favoriteBonus = 0.5;

  static const double analogousMaxDeg = 75;
  static const double complementaryMinDeg = 130;

  static const _badPairs = [
    _BadPair(NamedColor.black, NamedColor.brown, -1.5,
        'чёрный с коричневым обычно не сочетают'),
    _BadPair(NamedColor.black, NamedColor.navy, -1.0,
        'чёрный и тёмно-синий сливаются'),
  ];

  ColorAssessment assess(Outfit outfit, {NamedColor? favorite}) {
    final colors = outfit.items.map((i) => i.color).toList();
    final vivid = <NamedColor>{
      for (final c in colors)
        if (c.tone == ColorTone.vivid) c,
    }.toList();
    final vividItems = colors.where((c) => c.tone == ColorTone.vivid).length;

    var score = 0.0;
    final notes = <String>[];

    if (vivid.isEmpty) {
      score += neutralOnly;
      notes.add('Спокойная палитра без ярких пятен');
    } else if (vivid.length == 1) {
      final name = vivid.first.title.toLowerCase();
      if (vividItems >= 3) {
        score += oneColorEverywhere;
        notes.add('Смелый образ в одном цвете: $name');
      } else {
        score += oneAccent;
        notes.add('Один яркий акцент: $name');
      }
    } else if (vivid.length == 2) {
      final a = vivid[0], b = vivid[1];
      final names = '${a.title.toLowerCase()} и ${b.title.toLowerCase()}';
      final d = hueDistance(a.hue, b.hue);
      if (d <= analogousMaxDeg) {
        score += analogousPair;
        notes.add('Близкие оттенки: $names');
      } else if (d >= complementaryMinDeg) {
        score += complementaryPair;
        notes.add('Контрастная пара: $names');
      } else {
        score += clashingPair;
        notes.add('Два ярких цвета спорят: $names');
      }
    } else {
      score += perExtraVivid * (vivid.length - 2);
      notes.add('Слишком много ярких цветов');
    }

    for (final pair in _badPairs) {
      if (colors.contains(pair.a) && colors.contains(pair.b)) {
        score += pair.penalty;
        notes.add(pair.note[0].toUpperCase() + pair.note.substring(1));
      }
    }

    if (favorite != null && colors.contains(favorite)) {
      score += favoriteBonus;
      notes.add('Есть ваш любимый цвет');
    }

    return ColorAssessment(score, notes.join('. '));
  }

  double score(Outfit outfit, {NamedColor? favorite}) =>
      assess(outfit, favorite: favorite).score;
}