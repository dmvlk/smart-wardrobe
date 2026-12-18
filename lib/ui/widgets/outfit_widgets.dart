import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/wardrobe_repository.dart';
import '../../domain/category.dart';
import '../../domain/item.dart';
import '../../domain/outfit.dart';
import '../../domain/slot.dart';
import '../app_style.dart';

extension GarmentSize on Category {
  Size get cm => switch (this) {
    Category.cap => const Size(26, 16),
    Category.beanie => const Size(22, 24),
    Category.tshirt => const Size(66, 72),
    Category.shirt => const Size(62, 76),
    Category.hoodie => const Size(70, 74),
    Category.sweatshirt => const Size(72, 70),
    Category.cardigan => const Size(66, 70),
    Category.jacket => const Size(76, 76),
    Category.trousers => const Size(42, 105),
    Category.jeans => const Size(42, 105),
    Category.shorts => const Size(46, 50),
    Category.sneakers => const Size(32, 22),
    Category.shoes => const Size(32, 20),
    Category.sandals => const Size(30, 16),
  };
}

class ItemImage extends StatelessWidget {
  const ItemImage({
    super.key,
    required this.item,
    this.size,
    this.width,
    this.height,
  });

  final Item item;
  final double? size;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final file = context.read<WardrobeRepository>().cutoutFile(item);
    return SizedBox(
      width: width ?? size,
      height: height ?? size,
      child: Image.file(
        file,
        fit: BoxFit.contain,
        cacheWidth: 800,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
      ),
    );
  }
}

class OutfitCollage extends StatelessWidget {
  const OutfitCollage({super.key, required this.outfit});

  final Outfit outfit;

  @override
  Widget build(BuildContext context) {
    Item? one(Slot s) =>
        outfit.items.where((i) => i.category.slot == s).firstOrNull;

    final head = one(Slot.headwear);
    final upper = [
      Slot.outerwear,
      Slot.layer,
      Slot.top,
    ].map(one).whereType<Item>().toList();
    final bottom = one(Slot.bottom);
    final feet = one(Slot.footwear);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        Widget placed(
          Item item, {
          required double centerX,
          required double top,
          required double maxWidth,
          required double maxHeight,
        }) {
          final garmentSize = item.category.cm;
          final garmentWidth =
              maxWidth < maxHeight * garmentSize.width / garmentSize.height
              ? maxWidth
              : maxHeight * garmentSize.width / garmentSize.height;
          final garmentHeight =
              garmentWidth * garmentSize.height / garmentSize.width;
          return Positioned(
            left: centerX - garmentWidth / 2,
            top: top,
            width: garmentWidth,
            height: garmentHeight,
            child: ItemImage(
              item: item,
              width: garmentWidth,
              height: garmentHeight,
            ),
          );
        }

        final layers = <Widget>[];
        if (head != null) {
          layers.add(
            placed(
              head,
              centerX: width * .5,
              top: height * .02,
              maxWidth: width * .42,
              maxHeight: height * .11,
            ),
          );
        }
        if (bottom != null) {
          final scale = bottom.category == Category.shorts ? .75 : 1.0;
          layers.add(
            placed(
              bottom,
              centerX: width * .5,
              top: height * .38,
              maxWidth: width * .48 * scale,
              maxHeight: height * .48 * scale,
            ),
          );
        }
        if (feet != null) {
          layers.add(
            placed(
              feet,
              centerX: width * .5,
              top: height * .85,
              maxWidth: width * .58,
              maxHeight: height * .15,
            ),
          );
        }

        final mainUpper = upper.firstOrNull;
        if (mainUpper != null) {
          final backgroundLayers = upper
              .where((item) => item.id != mainUpper.id)
              .toList();
          for (var i = 0; i < backgroundLayers.length; i++) {
            final item = backgroundLayers[i];
            final scale = item.category.slot == Slot.top ? .85 : 1.0;
            layers.add(
              placed(
                item,
                centerX: width * (.66 + i * .02),
                top: height * .12,
                maxWidth: width * .68 * scale,
                maxHeight: height * .34 * scale,
              ),
            );
          }
          layers.add(
            placed(
              mainUpper,
              centerX: width * .5,
              top: height * .12,
              maxWidth: width * .68,
              maxHeight: height * .34,
            ),
          );
        }

        return Stack(clipBehavior: Clip.none, children: layers);
      },
    );
  }
}

class OutfitTile extends StatelessWidget {
  const OutfitTile({
    super.key,
    required this.outfit,
    required this.actionLabel,
    required this.actionIcon,
    required this.onAction,
  });

  final Outfit outfit;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: cardShape(),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          SizedBox(
            height: 300,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: OutfitCollage(outfit: outfit),
            ),
          ),
          const Divider(height: 1),
          TextButton.icon(
            onPressed: onAction,
            icon: Icon(actionIcon),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}