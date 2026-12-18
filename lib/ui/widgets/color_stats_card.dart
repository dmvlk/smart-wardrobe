import 'package:material_ui/material_ui.dart';

import '../../domain/color_stats.dart';
import '../app_style.dart';
import 'color_picker.dart';

class ColorStatsCard extends StatelessWidget {
  const ColorStatsCard({super.key, required this.stats});

  final ColorStats stats;

  @override
  Widget build(BuildContext context) {
    final favorite = stats.favorite;
    if (stats.isEmpty || favorite == null) return const SizedBox.shrink();

    final theme = Theme.of(context).textTheme;
    final top = stats.ranked.take(4).toList();

    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: cardShape(),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ваши цвета', style: theme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                ColorDot(color: favorite, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Любимый цвет: ${favorite.title}',
                          style: theme.titleSmall),
                      Text(
                        'есть в ${stats.countOf(favorite)} из '
                        '${stats.outfitCount} избранных образов',
                        style: theme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (final c in top)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    ColorDot(color: c, size: 14),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 96,
                      child: Text(c.title, style: theme.bodySmall),
                    ),
                    Expanded(
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: kBorder,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: stats.countOf(c) / stats.outfitCount,
                          child: Container(
                            decoration: BoxDecoration(
                              color: kAccent,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${stats.countOf(c)}', style: theme.bodySmall),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}