import 'package:material_ui/material_ui.dart';

import '../../domain/named_color.dart';
import '../app_style.dart';

class ColorDot extends StatelessWidget {
  const ColorDot({super.key, required this.color, this.size = 20});

  final NamedColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color(0xFF000000 | color.rgb),
        shape: BoxShape.circle,
        border: Border.all(color: kBorder),
      ),
    );
  }
}

class ColorPalette extends StatelessWidget {
  const ColorPalette({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final NamedColor? selected;
  final ValueChanged<NamedColor> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final c in NamedColor.values)
          GestureDetector(
            onTap: () => onSelected(c),
            child: Tooltip(
              message: c.title,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Color(0xFF000000 | c.rgb),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: c == selected ? kAccent : kBorder,
                    width: c == selected ? 3 : 1,
                  ),
                ),
                child: c == selected
                    ? Icon(
                        Icons.check,
                        size: 22,
                        color: c.isLight ? Colors.black : Colors.white,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

Future<NamedColor?> pickColor(BuildContext context, {NamedColor? current}) {
  return showModalBottomSheet<NamedColor>(
    context: context,
    backgroundColor: Colors.white,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Цвет вещи', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 12),
            ColorPalette(
              selected: current,
              onSelected: (c) => Navigator.pop(ctx, c),
            ),
          ],
        ),
      ),
    ),
  );
}