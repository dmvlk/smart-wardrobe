class Style {
  const Style({
    required this.id,
    required this.name,
    this.isBuiltIn = false,
  });

  final String id;
  final String name;
  final bool isBuiltIn;

  static const casualId = 'casual';
  static const classicId = 'classic';
  static const winterId = 'winter';

  static const builtIn = [
    Style(id: casualId, name: 'Повседневный', isBuiltIn: true),
    Style(id: classicId, name: 'Классический', isBuiltIn: true),
    Style(id: winterId, name: 'Зимний', isBuiltIn: true),
  ];
}