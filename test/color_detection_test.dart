import 'package:flutter_test/flutter_test.dart';
import 'package:smart_wardrobe/domain/color_math.dart';
import 'package:smart_wardrobe/domain/dominant_color.dart';
import 'package:smart_wardrobe/domain/named_color.dart';

/// Плоский список пикселей: [r, g, b, r, g, b, ...].
List<int> solid(int rgb, int count) => [
      for (var i = 0; i < count; i++) ...[
        (rgb >> 16) & 255,
        (rgb >> 8) & 255,
        rgb & 255,
      ],
    ];

int clamp(num v) => v.round().clamp(0, 255);

List<int> scaled(int rgb, double k, int count) => [
      for (var i = 0; i < count; i++) ...[
        clamp(((rgb >> 16) & 255) * k),
        clamp(((rgb >> 8) & 255) * k),
        clamp((rgb & 255) * k),
      ],
    ];

void main() {
  group('Lab', () {
    test('чёрный и белый на краях шкалы светлоты', () {
      expect(rgbToLab(0, 0, 0).l, closeTo(0, 0.5));
      expect(rgbToLab(255, 255, 255).l, closeTo(100, 0.5));
    });

    test('серый не имеет цветового оттенка', () {
      final lab = rgbToLab(128, 128, 128);
      expect(lab.a, closeTo(0, 0.5));
      expect(lab.b, closeTo(0, 0.5));
    });
  });

  group('палитра', () {
    test('эталон каждого цвета определяется как он сам', () {
      for (final c in NamedColor.values) {
        expect(NamedColor.nearest(c.lab), equals(c), reason: c.title);
      }
    });

    test('fromName читает имя из базы и не падает на мусоре', () {
      expect(NamedColor.fromName('red'), equals(NamedColor.red));
      expect(NamedColor.fromName('нет такого'), isNull);
      expect(NamedColor.fromName(null), isNull);
    });
  });

  group('главный цвет вещи', () {
    test('однотонная вещь', () {
      expect(dominantNamedColor(solid(0xC62828, 200)), equals(NamedColor.red));
      expect(dominantNamedColor(solid(0x1A1A1A, 200)), equals(NamedColor.black));
      expect(dominantNamedColor(solid(0x2E8B57, 200)), equals(NamedColor.green));
    });

    test('тени и складки не меняют цвет', () {
      // Красная вещь: половина пикселей светлее, половина темнее.
      final px = [
        ...scaled(0xC62828, 1.1, 100),
        ...scaled(0xC62828, 0.9, 100),
      ];
      expect(dominantNamedColor(px), equals(NamedColor.red));
    });

    test('небольшой принт не перебивает основной цвет', () {
      // Белая футболка, 15% площади занимает красный принт.
      final px = [...solid(0xF2F2EE, 170), ...solid(0xC62828, 30)];
      expect(dominantNamedColor(px), equals(NamedColor.white));
    });

    test('большой принт выигрывает, если он занимает больше половины', () {
      final px = [...solid(0xF2F2EE, 60), ...solid(0x2F5DA8, 140)];
      expect(dominantNamedColor(px), equals(NamedColor.blue));
    });

    test('при сдвиге яркости на 15% результат в основном тот же', () {
      var stable = 0;
      for (final c in NamedColor.values) {
        for (final k in [0.85, 1.15]) {
          if (dominantNamedColor(scaled(c.rgb, k, 50)) == c) stable++;
        }
      }
      // Из 32 проверок допускаем несколько соседних цветов (например, бежевый и хаки).
      expect(stable, greaterThan(28));
    });

    test('результат не зависит от случайности', () {
      final px = [...solid(0xF2F2EE, 100), ...solid(0xC62828, 40), ...solid(0x1A1A1A, 20)];
      final first = dominantNamedColor(px);
      for (var i = 0; i < 5; i++) {
        expect(dominantNamedColor(px), equals(first));
      }
    });

    test('пустой список пикселей — ошибка', () {
      expect(() => dominantNamedColor([]), throwsArgumentError);
    });

    test('один пиксель тоже работает', () {
      expect(dominantNamedColor([198, 40, 40]), equals(NamedColor.red));
    });
  });
}
