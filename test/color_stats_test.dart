import 'package:flutter_test/flutter_test.dart';
import 'package:smart_wardrobe/domain/category.dart';
import 'package:smart_wardrobe/domain/color_stats.dart';
import 'package:smart_wardrobe/domain/named_color.dart';
import 'package:smart_wardrobe/domain/outfit.dart';

import 'helpers.dart';

Outfit outfit(String id, NamedColor top, NamedColor bottom, NamedColor shoes) =>
    Outfit([
      makeItem('t$id', Category.tshirt, top),
      makeItem('b$id', Category.jeans, bottom),
      makeItem('s$id', Category.sneakers, shoes),
    ]);

void main() {
  group('статистика цветов', () {
    test('пустое избранное', () {
      final s = ColorStats.of([]);
      expect(s.isEmpty, isTrue);
      expect(s.favorite, isNull);
      expect(s.mostFrequent, isNull);
    });

    test('любимый цвет — самый частый среди ненейтральных', () {
      final s = ColorStats.of([
        outfit('1', NamedColor.white, NamedColor.lightBlue, NamedColor.red),
        outfit('2', NamedColor.black, NamedColor.lightBlue, NamedColor.red),
        outfit('3', NamedColor.white, NamedColor.lightBlue, NamedColor.green),
      ]);
      // Голубой встречается во всех трёх образах, но он нейтральный.
      expect(s.mostFrequent, equals(NamedColor.lightBlue));
      expect(s.favorite, equals(NamedColor.red));
      expect(s.countOf(NamedColor.red), equals(2));
    });

    test('цвет считается один раз на образ', () {
      final s = ColorStats.of([
        outfit('1', NamedColor.red, NamedColor.red, NamedColor.red),
      ]);
      expect(s.countOf(NamedColor.red), equals(1));
    });

    test('если в избранном только нейтральные цвета, берётся самый частый', () {
      final s = ColorStats.of([
        outfit('1', NamedColor.white, NamedColor.lightBlue, NamedColor.black),
        outfit('2', NamedColor.white, NamedColor.navy, NamedColor.gray),
      ]);
      // Белый в двух образах, остальные по одному разу.
      expect(s.favorite, equals(NamedColor.white));
    });

    test('при равенстве побеждает цвет, объявленный в палитре раньше', () {
      final s = ColorStats.of([
        outfit('1', NamedColor.white, NamedColor.lightBlue, NamedColor.red),
        outfit('2', NamedColor.white, NamedColor.lightBlue, NamedColor.green),
      ]);
      // Красный и зелёный по одному разу; red объявлен в палитре раньше green.
      expect(s.favorite, equals(NamedColor.red));
    });
  });
}
