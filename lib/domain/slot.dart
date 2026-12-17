enum Slot {
  headwear(required: false),
  top(required: true),
  layer(required: false),
  outerwear(required: false),
  bottom(required: true),
  footwear(required: true);

  const Slot({required this.required});
  final bool required;
}