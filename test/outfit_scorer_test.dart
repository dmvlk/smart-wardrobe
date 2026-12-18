import 'package:flutter_test/flutter_test.dart';
import 'package:smart_wardrobe/domain/category.dart';
import 'package:smart_wardrobe/domain/named_color.dart';
import 'package:smart_wardrobe/domain/outfit.dart';
import 'package:smart_wardrobe/domain/outfit_scorer.dart';

import 'helpers.dart';

Outfit outfit(NamedColor top, NamedColor bottom, NamedColor shoes) => Outfit([
      makeItem('t', Category.tshirt, top),
      makeItem('b', Category.jeans, bottom),
      makeItem('s', Category.sneakers, shoes),
    ]);

void main() {
  const scorer = OutfitScorer();

  group('цветовая гармония', () {
    test('только нейтральные цвета', () {
      final a = scorer.assess(
          outfit(NamedColor.white, NamedColor.lightBlue, NamedColor.black));
      expect(a.score, equals(OutfitScorer.neutralOnly));
    });

    test('один яркий акцент на нейтральной базе — лучший вариант', () {
      final a = scorer.assess(
          outfit(NamedColor.white, NamedColor.lightBlue, NamedColor.red));
      expect(a.score, equals(OutfitScorer.oneAccent));
      expect(a.reason, contains('акцент'));
    });

    test('природные цвета не считаются ярким акцентом', () {
      final a = scorer.assess(
          outfit(NamedColor.khaki, NamedColor.lightBlue, NamedColor.red));
      expect(a.score, equals(OutfitScorer.oneAccent));
    });

    test('близкие оттенки (красный и розовый)', () {
      final a = scorer.assess(
          outfit(NamedColor.red, NamedColor.lightBlue, NamedColor.pink));
      expect(a.score, equals(OutfitScorer.analogousPair));
    });

    test('контрастная пара (красный и зелёный)', () {
      final a = scorer.assess(
          outfit(NamedColor.red, NamedColor.lightBlue, NamedColor.green));
      expect(a.score, equals(OutfitScorer.complementaryPair));
    });

    test('два спорящих ярких цвета (жёлтый и зелёный)', () {
      final a = scorer.assess(
          outfit(NamedColor.yellow, NamedColor.lightBlue, NamedColor.green));
      expect(a.score, equals(OutfitScorer.clashingPair));
    });

    test('три ярких цвета — пёстро', () {
      final a = scorer.assess(
          outfit(NamedColor.red, NamedColor.green, NamedColor.yellow));
      expect(a.score, equals(OutfitScorer.perExtraVivid));
    });

    test('весь образ в одном ярком цвете оценивается ниже одного акцента', () {
      final a = scorer.assess(
          outfit(NamedColor.red, NamedColor.red, NamedColor.red));
      expect(a.score, equals(OutfitScorer.oneColorEverywhere));
      expect(a.score < OutfitScorer.oneAccent, isTrue);
    });

    test('чёрный с коричневым — штраф', () {
      final a = scorer.assess(
          outfit(NamedColor.black, NamedColor.brown, NamedColor.white));
      expect(a.score, equals(OutfitScorer.neutralOnly - 1.5));
    });

    test('любимый цвет даёт небольшой бонус', () {
      final o = outfit(NamedColor.white, NamedColor.lightBlue, NamedColor.red);
      final plain = scorer.score(o);
      final liked = scorer.score(o, favorite: NamedColor.red);
      expect(liked - plain, closeTo(OutfitScorer.favoriteBonus, 0.0001));
      expect(scorer.score(o, favorite: NamedColor.green), equals(plain));
    });

    test('оценка не зависит от порядка вещей', () {
      final a = Outfit([
        makeItem('t', Category.tshirt, NamedColor.red),
        makeItem('b', Category.jeans, NamedColor.green),
      ]);
      final b = Outfit([
        makeItem('b', Category.jeans, NamedColor.green),
        makeItem('t', Category.tshirt, NamedColor.red),
      ]);
      expect(scorer.score(a), equals(scorer.score(b)));
    });
  });
}
