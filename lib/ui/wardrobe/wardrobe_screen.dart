import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/wardrobe_repository.dart';
import '../../domain/category.dart';
import '../app_style.dart';
import '../widgets/color_stats_card.dart';
import '../widgets/outfit_widgets.dart';
import 'category_items_screen.dart';
import 'custom_outfit_screen.dart';

class WardrobeScreen extends StatelessWidget {
  const WardrobeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: accentAppBar(
          title: const Text('Гардероб'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'Вещи'),
              Tab(text: 'Избранное'),
              Tab(text: 'Дизлайки'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: kAccent,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('Свой образ'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CustomOutfitScreen()),
          ),
        ),
        body: const TabBarView(
          children: [_CategoriesTab(), _FavoritesTab(), _DislikedTab()],
        ),
      ),
    );
  }
}

class _CategoriesTab extends StatelessWidget {
  const _CategoriesTab();

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<WardrobeRepository>();
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.05,
      ),
      itemCount: Category.values.length,
      itemBuilder: (context, i) {
        final category = Category.values[i];
        final list =
            repo.items.where((it) => it.category == category).toList();
        return Card(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: cardShape(),
          clipBehavior: Clip.antiAlias,
          margin: EdgeInsets.zero,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CategoryItemsScreen(category: category),
              ),
            ),
            child: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: list.isEmpty
                        ? const Icon(Icons.checkroom_outlined,
                            size: 40, color: kBorder)
                        : ItemImage(item: list.first),
                  ),
                ),
                Text(
                  category.title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    list.isEmpty ? 'пусто' : '${list.length} шт.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<WardrobeRepository>();
    final list = repo.favorites;
    if (list.isEmpty) {
      return const _Empty('Здесь будут образы, которые вам понравились');
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 96),
      children: [
        ColorStatsCard(stats: repo.colorStats),
        for (final o in list)
          OutfitTile(
            outfit: o,
            actionLabel: 'Убрать из избранного',
            actionIcon: Icons.favorite_border,
            onAction: () => repo.unrate(o),
          ),
      ],
    );
  }
}

class _DislikedTab extends StatelessWidget {
  const _DislikedTab();

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<WardrobeRepository>();
    final list = repo.disliked;
    if (list.isEmpty) {
      return const _Empty(
        'Здесь будут скрытые образы.\n'
        'Если нажали «Не нравится» случайно, их можно вернуть.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 96),
      children: [
        for (final o in list)
          OutfitTile(
            outfit: o,
            actionLabel: 'Вернуть в подборку',
            actionIcon: Icons.undo,
            onAction: () => repo.unrate(o),
          ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, textAlign: TextAlign.center),
        ),
      );
}