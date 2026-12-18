import 'dart:math';

import 'category.dart';
import 'item.dart';
import 'named_color.dart';
import 'outfit.dart';
import 'outfit_scorer.dart';
import 'slot.dart';
import 'style.dart';

class _Pool {
  _Pool(this.styleId, this.bySlot);
  final String styleId;
  final Map<Slot, List<Item>> bySlot;
}

/// Подбирает образы в два шага.
///
/// 1. Генерация кандидатов по правилам структуры: в образ идут только вещи
///    одного общего стиля, обязательны верх, низ и обувь, остальные слоты
///    добавляются с некоторой вероятностью. Исключённые комбинации
///    (дизлайки, лайки, уже показанные) пропускаются.
/// 2. Оценка кандидатов по цветовой гармонии ([OutfitScorer]). К оценке
///    добавляется небольшая случайная добавка, чтобы образы с близкими
///    оценками не повторялись из раза в раз. Берутся лучшие.
class OutfitGenerator {
  OutfitGenerator({Random? random, this.scorer = const OutfitScorer()})
      : _random = random ?? Random();

  final Random _random;
  final OutfitScorer scorer;

  static const double jitter = 1.0;

  static const int candidatesPerOutfit = 12;

  List<Outfit> generate({
    required List<Item> items,
    required List<Style> styles,
    required Set<String> excludedKeys,
    int count = 4,
    NamedColor? favoriteColor,
  }) {
    final pools = _pools(items, styles);
    if (pools.isEmpty) return [];

    final wanted = count * candidatesPerOutfit;
    final seen = <String>{...excludedKeys};
    final candidates = <Outfit>[];
    for (var attempt = 0; attempt < 600 && candidates.length < wanted; attempt++) {
      final pool = pools[_random.nextInt(pools.length)];
      final outfit = _build(pool);
      // add вернёт false, если такой ключ уже был (исключён или повтор).
      if (seen.add(outfit.key)) candidates.add(outfit);
    }

    final ranked = [
      for (final o in candidates)
        (
          outfit: o,
          rank: scorer.score(o, favorite: favoriteColor) +
              _random.nextDouble() * jitter,
        ),
    ]..sort((a, b) => b.rank.compareTo(a.rank));

    return [for (final r in ranked.take(count)) r.outfit];
  }

  List<_Pool> _pools(List<Item> items, List<Style> styles) {
    final pools = <_Pool>[];
    for (final style in styles) {
      final bySlot = <Slot, List<Item>>{};
      for (final item in items) {
        if (item.styleIds.contains(style.id)) {
          bySlot.putIfAbsent(item.category.slot, () => []).add(item);
        }
      }
      final ok = Slot.values
          .where((s) => s.required)
          .every((s) => (bySlot[s] ?? []).isNotEmpty);
      if (ok) pools.add(_Pool(style.id, bySlot));
    }
    return pools;
  }

  Outfit _build(_Pool pool) {
    final bySlot = pool.bySlot;
    final top = _pick(bySlot[Slot.top]!);
    final chosen = <Item>[
      top,
      _pick(bySlot[Slot.bottom]!),
      _pick(bySlot[Slot.footwear]!),
    ];

    final layers = bySlot[Slot.layer];
    if (layers != null && top.category != Category.hoodie && _chance(0.4)) {
      chosen.add(_pick(layers));
    }

    final outer = bySlot[Slot.outerwear];
    if (outer != null && _chance(pool.styleId == Style.winterId ? 1.0 : 0.3)) {
      chosen.add(_pick(outer));
    }

    final headwear = bySlot[Slot.headwear];
    final hasJacket = chosen.any((item) => item.category == Category.jacket);
    if (headwear != null && hasJacket && _chance(0.3)) {
      chosen.add(_pick(headwear));
    }
    return Outfit(chosen);
  }

  Item _pick(List<Item> list) => list[_random.nextInt(list.length)];
  bool _chance(double p) => _random.nextDouble() < p;
}