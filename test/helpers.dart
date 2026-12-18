import 'package:smart_wardrobe/domain/category.dart';
import 'package:smart_wardrobe/domain/item.dart';
import 'package:smart_wardrobe/domain/named_color.dart';
import 'package:smart_wardrobe/domain/style.dart';

/// Быстрое создание вещи для тестов.
Item makeItem(
  String id,
  Category category,
  NamedColor color, {
  Set<String> styles = const {Style.casualId},
}) =>
    Item(
      id: id,
      category: category,
      originalFile: '$id-original',
      cutoutFile: '$id.png',
      styleIds: styles,
      color: color,
      createdAt: DateTime(2026),
    );
