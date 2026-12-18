import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_wardrobe/domain/category.dart';
import 'package:smart_wardrobe/domain/named_color.dart';
import 'package:smart_wardrobe/domain/outfit_generator.dart';
import 'package:smart_wardrobe/domain/outfit_scorer.dart';
import 'package:smart_wardrobe/domain/slot.dart';
import 'package:smart_wardrobe/domain/style.dart';

import 'helpers.dart';

void main() {
  final styles = Style.builtIn;

  group('подбор образов: структура', () {
    test('без обязательных слотов образ не собирается', () {
      final items = [
        makeItem('t', Category.tshirt, NamedColor.white),
        makeItem('b', Category.jeans, NamedColor.lightBlue),
        // обуви нет
      ];
      final result = OutfitGenerator(random: Random(1))
          .generate(items: items, styles: styles, excludedKeys: {});
      expect(result, isEmpty);
    });

    test('в каждом образе есть верх, низ и обувь', () {
      final items = [
        makeItem('t1', Category.tshirt, NamedColor.white),
        makeItem('t2', Category.shirt, NamedColor.blue),
        makeItem('b1', Category.jeans, NamedColor.lightBlue),
        makeItem('b2', Category.trousers, NamedColor.black),
        makeItem('s1', Category.sneakers, NamedColor.white),
        makeItem('s2', Category.shoes, NamedColor.black),
      ];
      final result = OutfitGenerator(random: Random(2))
          .generate(items: items, styles: styles, excludedKeys: {}, count: 4);
      expect(result, isNotEmpty);
      for (final o in result) {
        final slots = o.items.map((i) => i.category.slot).toSet();
        expect(slots.containsAll([Slot.top, Slot.bottom, Slot.footwear]), isTrue);
      }
    });

    test('вещи в образе только из одного стиля', () {
      final items = [
        makeItem('t1', Category.tshirt, NamedColor.white, styles: {Style.casualId}),
        makeItem('b1', Category.jeans, NamedColor.lightBlue, styles: {Style.casualId}),
        makeItem('s1', Category.sneakers, NamedColor.white, styles: {Style.casualId}),
        // классические вещи есть, но образа из них не собрать: нет обуви
        makeItem('t2', Category.shirt, NamedColor.white, styles: {Style.classicId}),
        makeItem('b2', Category.trousers, NamedColor.black, styles: {Style.classicId}),
      ];
      final result = OutfitGenerator(random: Random(3))
          .generate(items: items, styles: styles, excludedKeys: {}, count: 4);
      for (final o in result) {
        for (final i in o.items) {
          expect(i.styleIds.contains(Style.casualId), isTrue);
        }
      }
    });

    test('образы не повторяются', () {
      final items = [
        for (var i = 0; i < 3; i++) makeItem('t$i', Category.tshirt, NamedColor.white),
        for (var i = 0; i < 3; i++) makeItem('b$i', Category.jeans, NamedColor.lightBlue),
        for (var i = 0; i < 3; i++) makeItem('s$i', Category.sneakers, NamedColor.black),
      ];
      final result = OutfitGenerator(random: Random(4))
          .generate(items: items, styles: styles, excludedKeys: {}, count: 4);
      final keys = result.map((o) => o.key).toSet();
      expect(keys.length, equals(result.length));
    });

    test('по зимнему стилю в образ добавляется куртка', () {
      final w = {Style.winterId};
      final items = [
        makeItem('t', Category.hoodie, NamedColor.gray, styles: w),
        makeItem('b', Category.jeans, NamedColor.navy, styles: w),
        makeItem('s', Category.sneakers, NamedColor.black, styles: w),
        makeItem('j', Category.jacket, NamedColor.black, styles: w),
      ];
      final result = OutfitGenerator(random: Random(5))
          .generate(items: items, styles: styles, excludedKeys: {}, count: 1);
      expect(result.first.items.any((i) => i.category == Category.jacket), isTrue);
    });

    test('шапка не добавляется в образ без куртки', () {
      final w = {Style.winterId};
      final items = [
        makeItem('t', Category.hoodie, NamedColor.gray, styles: w),
        makeItem('b', Category.shorts, NamedColor.black, styles: w),
        makeItem('s', Category.sneakers, NamedColor.white, styles: w),
        makeItem('h', Category.beanie, NamedColor.red, styles: w),
      ];
      final result = OutfitGenerator(random: Random(6))
          .generate(items: items, styles: styles, excludedKeys: {}, count: 4);

      expect(result, isNotEmpty);
      expect(
        result.every(
          (outfit) =>
              outfit.items.every((item) => item.category != Category.beanie),
        ),
        isTrue,
      );
    });

    test('головной убор добавляется только вместе с курткой', () {
      final w = {Style.winterId};
      final items = [
        makeItem('t', Category.hoodie, NamedColor.gray, styles: w),
        makeItem('b', Category.jeans, NamedColor.navy, styles: w),
        makeItem('s', Category.sneakers, NamedColor.black, styles: w),
        makeItem('j', Category.jacket, NamedColor.black, styles: w),
        makeItem('h', Category.beanie, NamedColor.red, styles: w),
      ];
      final result = OutfitGenerator(random: Random(7))
          .generate(items: items, styles: styles, excludedKeys: {}, count: 4);

      final outfitsWithHeadwear = result.where(
        (outfit) =>
            outfit.items.any((item) => item.category == Category.beanie),
      );
      expect(outfitsWithHeadwear, isNotEmpty);
      for (final outfit in outfitsWithHeadwear) {
        expect(
          outfit.items.any((item) => item.category == Category.jacket),
          isTrue,
        );
      }
    });
  });

  group('подбор образов: цвет', () {
    test('выбирается образ с лучшим сочетанием цветов', () {
      // Красная футболка и голубые джинсы. Две пары обуви: зелёная даёт
      // «контрастную пару» (+1), чёрная даёт «один акцент» (+3).
      final items = [
        makeItem('t', Category.tshirt, NamedColor.red),
        makeItem('b', Category.jeans, NamedColor.lightBlue),
        makeItem('green', Category.sneakers, NamedColor.green),
        makeItem('black', Category.sneakers, NamedColor.black),
      ];
      // Разница в оценке (2 балла) больше случайной добавки (1 балл),
      // поэтому результат не зависит от случайности.
      for (var seed = 0; seed < 20; seed++) {
        final result = OutfitGenerator(random: Random(seed))
            .generate(items: items, styles: styles, excludedKeys: {}, count: 1);
        expect(result.first.items.any((i) => i.id == 'black'), isTrue,
            reason: 'seed $seed');
      }
    });

    test('в среднем образы лучше, чем при случайном выборе', () {
      // Гардероб с яркими вещами: часть сочетаний явно неудачна.
      final items = [
        makeItem('t1', Category.tshirt, NamedColor.red),
        makeItem('t2', Category.tshirt, NamedColor.yellow),
        makeItem('t3', Category.tshirt, NamedColor.white),
        makeItem('t4', Category.tshirt, NamedColor.purple),
        makeItem('b1', Category.jeans, NamedColor.lightBlue),
        makeItem('b2', Category.trousers, NamedColor.green),
        makeItem('b3', Category.shorts, NamedColor.orange),
        makeItem('s1', Category.sneakers, NamedColor.black),
        makeItem('s2', Category.sneakers, NamedColor.blue),
        makeItem('s3', Category.sneakers, NamedColor.pink),
      ];
      const scorer = OutfitScorer();
      double average(List<double> v) => v.reduce((a, b) => a + b) / v.length;

      final smart = <double>[];
      final random = <double>[];
      for (var seed = 0; seed < 40; seed++) {
        final g = OutfitGenerator(random: Random(seed));
        for (final o in g.generate(items: items, styles: styles, excludedKeys: {}, count: 4)) {
          smart.add(scorer.score(o));
        }
        // «Случайный» подбор: тот же генератор без оценки (берём первых кандидатов).
        final blind = OutfitGenerator(random: Random(seed), scorer: const _Flat());
        for (final o in blind.generate(items: items, styles: styles, excludedKeys: {}, count: 4)) {
          random.add(scorer.score(o));
        }
      }
      expect(average(smart), greaterThan(average(random) + 1.0));
    });
  });

  group('дизлайки и исключения', () {
    final items = [
      makeItem('t1', Category.tshirt, NamedColor.white),
      makeItem('b1', Category.jeans, NamedColor.lightBlue),
      makeItem('s1', Category.sneakers, NamedColor.black),
      makeItem('s2', Category.sneakers, NamedColor.white),
    ];

    test('блокируется вся связка целиком, а не отдельные вещи', () {
      // Дизлайк: футболка + джинсы + кроссовки s1.
      final disliked = {'b1|s1|t1'};
      final result = OutfitGenerator(random: Random(7))
          .generate(items: items, styles: styles, excludedKeys: disliked, count: 4);
      // Те же футболка и джинсы остаются доступны, но уже с другими кроссовками.
      expect(result.length, equals(1));
      expect(result.single.key, equals('b1|s2|t1'));
    });

    test('если исключены все комбинации, образов нет', () {
      final all = {'b1|s1|t1', 'b1|s2|t1'};
      final result = OutfitGenerator(random: Random(8))
          .generate(items: items, styles: styles, excludedKeys: all, count: 4);
      expect(result, isEmpty);
    });
  });
}

/// Оценщик-заглушка: всем образам одна оценка, значит, выбор случайный.
class _Flat extends OutfitScorer {
  const _Flat();
  @override
  ColorAssessment assess(outfit, {NamedColor? favorite}) =>
      const ColorAssessment(0, '');
}
