import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/wardrobe_repository.dart';
import '../../domain/item.dart';
import '../../domain/outfit.dart';
import '../../domain/slot.dart';
import '../app_style.dart';
import '../widgets/outfit_widgets.dart';

class CustomOutfitScreen extends StatefulWidget {
  const CustomOutfitScreen({super.key});

  @override
  State<CustomOutfitScreen> createState() => _CustomOutfitScreenState();
}

class _CustomOutfitScreenState extends State<CustomOutfitScreen> {
  final Map<Slot, Item> _chosen = {};

  static String _title(Slot s) => switch (s) {
        Slot.headwear => 'Головной убор',
        Slot.top => 'Верх',
        Slot.layer => 'Дополнительный слой',
        Slot.outerwear => 'Верхняя одежда',
        Slot.bottom => 'Низ',
        Slot.footwear => 'Обувь',
      };

  bool get _ready =>
      Slot.values.where((s) => s.required).every(_chosen.containsKey);

  Future<void> _save() async {
    final repo = context.read<WardrobeRepository>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await repo.rate(Outfit(_chosen.values.toList()), liked: true);
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Образ сохранён в избранном')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<WardrobeRepository>();

    return Scaffold(
      appBar: accentAppBar(title: const Text('Свой образ')),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            child: _chosen.isEmpty
                ? const Center(child: Text('Выберите вещи ниже'))
                : Padding(
                    padding: const EdgeInsets.all(12),
                    child: OutfitCollage(
                      outfit: Outfit(_chosen.values.toList()),
                    ),
                  ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final slot in Slot.values) _section(repo, slot),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _ready ? _save : null,
            child: Text(
              _ready
                  ? 'Сохранить в избранное'
                  : 'Нужны верх, низ и обувь',
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(WardrobeRepository repo, Slot slot) {
    final options = repo.items.where((i) => i.category.slot == slot).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 0, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            slot.required ? _title(slot) : '${_title(slot)} (по желанию)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          if (options.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Нет вещей этого типа'),
            )
          else
            SizedBox(
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final item in options)
                    _OptionTile(
                      item: item,
                      selected: _chosen[slot]?.id == item.id,
                      onTap: () => setState(() {
                        if (_chosen[slot]?.id == item.id) {
                          _chosen.remove(slot);
                        } else {
                          _chosen[slot] = item;
                        }
                      }),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final Item item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 84,
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? kAccent : kBorder,
            width: selected ? 3 : 1,
          ),
        ),
        child: ItemImage(item: item),
      ),
    );
  }
}