import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/wardrobe_repository.dart';
import '../../domain/category.dart';
import '../../domain/item.dart';
import '../app_style.dart';
import '../widgets/color_picker.dart';
import '../widgets/outfit_widgets.dart';

class CategoryItemsScreen extends StatefulWidget {
  const CategoryItemsScreen({super.key, required this.category});

  final Category category;

  @override
  State<CategoryItemsScreen> createState() => _CategoryItemsScreenState();
}

class _CategoryItemsScreenState extends State<CategoryItemsScreen> {
  String? _styleId;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<WardrobeRepository>();
    final shown = repo.items.where((i) {
      if (i.category != widget.category) return false;
      if (_styleId != null && !i.styleIds.contains(_styleId)) return false;
      return true;
    }).toList();

    return Scaffold(
      appBar: accentAppBar(title: Text(widget.category.title)),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Все стили'),
                    selected: _styleId == null,
                    onSelected: (_) => setState(() => _styleId = null),
                  ),
                ),
                for (final s in repo.styles)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.name),
                      selected: _styleId == s.id,
                      onSelected: (_) => setState(() => _styleId = s.id),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? const Center(child: Text('Здесь пока пусто'))
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (_, i) => _ItemTile(item: shown[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

enum _ItemAction { delete, color }

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item});
  final Item item;

  Future<void> _open(BuildContext context) async {
    final repo = context.read<WardrobeRepository>();
    final styleNames = repo.styles
        .where((s) => item.styleIds.contains(s.id))
        .map((s) => s.name)
        .join(', ');

    final action = await showDialog<_ItemAction>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(item.category.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 240, child: ItemImage(item: item)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ColorDot(color: item.color),
                const SizedBox(width: 8),
                Text(item.color.title),
              ],
            ),
            const SizedBox(height: 8),
            Text(styleNames.isEmpty ? 'Без стиля' : styleNames),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, _ItemAction.delete),
            child: const Text('Удалить'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, _ItemAction.color),
            child: const Text('Цвет'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
    if (action == null || !context.mounted) return;

    if (action == _ItemAction.color) {
      final picked = await pickColor(context, current: item.color);
      if (picked != null && picked != item.color) {
        await repo.setColor(item, picked);
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Удалить вещь?'),
        content: const Text(
          'Вместе с ней удалятся образы, в которых она участвует.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed == true) await repo.deleteItem(item);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: cardShape(),
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: ItemImage(item: item),
        ),
      ),
    );
  }
}