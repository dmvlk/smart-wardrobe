import 'named_color.dart';
import 'outfit.dart';

class ColorStats {
  const ColorStats._(this.outfitCount, this._counts);

  final int outfitCount;

  final Map<NamedColor, int> _counts;

  static const empty = ColorStats._(0, {});

  factory ColorStats.of(Iterable<Outfit> favorites) {
    final counts = <NamedColor, int>{};
    var n = 0;

    for (final o in favorites) {
      n++;
      for (final c in {for (final i in o.items) i.color}) {
        counts[c] = (counts[c] ?? 0) + 1;
      }
    }
    return ColorStats._(n, counts);
  }

  bool get isEmpty => outfitCount == 0;

  int countOf(NamedColor c) => _counts[c] ?? 0;
  
  List<NamedColor> get ranked {
    final list = _counts.keys.toList();
    list.sort((a, b) {
      final byCount = _counts[b]!.compareTo(_counts[a]!);
      return byCount != 0 ? byCount : a.index.compareTo(b.index);
    });
    return list;
  }

  NamedColor? get mostFrequent => ranked.isEmpty ? null : ranked.first;

  NamedColor? get favorite {
    for (final c in ranked) {
      if (c.tone != ColorTone.neutral) return c;
    }

    return mostFrequent;
  }
}