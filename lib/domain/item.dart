import 'category.dart';

class Item {
  const Item({
    required this.id,
    required this.category,
    required this.originalFile,
    required this.cutoutFile,
    required this.styleIds,
    required this.createdAt,
  });

  final String id;
  final Category category;

  final String originalFile;
  final String cutoutFile;

  final Set<String> styleIds;
  final DateTime createdAt;
}