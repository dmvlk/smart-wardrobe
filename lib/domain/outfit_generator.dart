import 'dart:math';
import 'category.dart';
import 'item.dart';
import 'outfit.dart';
import 'slot.dart';
import 'style.dart';

class _Pool {
  _Pool(this.styleId, this.bySlot);
  final String styleId;
  final Map<Slot, List<Item>> bySlot;
}

/// Подбирает образы по правилам:
/// 1. в образ идут только вещи одного общего стиля;
/// 2. обязательны верх, низ и обувь;
/// 3. остальные слоты добавляются с некоторой вероятностью;
/// 4. исключённые комбинации (дизлайки, лайки, уже показанные) пропускаются.
class OutfitGenerator {
  OutfitGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  List<Outfit> generate({
    required List<Item> items,
    required List<Style> styles,
    required Set<String> excludedKeys,
    int count = 4,
  }) {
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
    if (pools.isEmpty) return [];

    final result = <Outfit>[];
    final seen = <String>{...excludedKeys};
    for (var attempt = 0; attempt < 300 && result.length < count; attempt++) {
      final pool = pools[_random.nextInt(pools.length)];
      final outfit = _build(pool);
      if (seen.add(outfit.key)) result.add(outfit);
    }
    return result;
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
    if (outer != null &&
        _chance(pool.styleId == Style.winterId ? 1.0 : 0.3)) {
      chosen.add(_pick(outer));
    }

    final headwear = bySlot[Slot.headwear];
    if (headwear != null && _chance(0.3)) {
      chosen.add(_pick(headwear));
    }
    return Outfit(chosen);
  }

  Item _pick(List<Item> list) => list[_random.nextInt(list.length)];
  bool _chance(double p) => _random.nextDouble() < p;
}