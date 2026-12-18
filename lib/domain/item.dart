import 'category.dart';
import 'named_color.dart';

class Item {
  const Item({
    required this.id,
    required this.category,
    required this.originalFile,
    required this.cutoutFile,
    required this.styleIds,
    required this.createdAt,
    required this.color,
  });

  final String id;
  final Category category;

  final String originalFile;
  final String cutoutFile;

  final Set<String> styleIds;
  final DateTime createdAt;
  
  final NamedColor color;

  Item copyWith({NamedColor? color}) => Item(
        id: id,
        category: category,
        originalFile: originalFile,
        cutoutFile: cutoutFile,
        styleIds: styleIds,
        color: color ?? this.color,
        createdAt: createdAt,
      );
}