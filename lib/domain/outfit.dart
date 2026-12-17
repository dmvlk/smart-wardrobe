import 'item.dart';

class Outfit {
  Outfit(List<Item> items)
      : items = List.of(items)
          ..sort((a, b) =>
              a.category.slot.index.compareTo(b.category.slot.index));

  final List<Item> items;

  String get key {
    final ids = items.map((i) => i.id).toList()..sort();
    return ids.join('|');
  }
}