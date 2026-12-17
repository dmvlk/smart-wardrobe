import 'slot.dart';
import 'style.dart';

enum Category {
  cap('Кепка', Slot.headwear),
  beanie('Зимняя шапка', Slot.headwear, autoStyleIds: {Style.winterId}),
  tshirt('Футболка', Slot.top),
  shirt('Рубашка', Slot.top),
  hoodie('Худи', Slot.top),
  sweatshirt('Толстовка', Slot.layer),
  cardigan('Кардиган', Slot.layer),
  jacket('Куртка', Slot.outerwear, autoStyleIds: {Style.winterId}),
  trousers('Брюки', Slot.bottom),
  jeans('Джинсы', Slot.bottom),
  shorts('Шорты', Slot.bottom),
  sneakers('Кроссовки', Slot.footwear),
  shoes('Туфли', Slot.footwear),
  sandals('Сандалии', Slot.footwear);

  const Category(this.title, this.slot, {this.autoStyleIds = const {}});

  final String title;

  final Slot slot;


  final Set<String> autoStyleIds;
}