import 'package:material_ui/material_ui.dart';

const kAccent = Color(0xFF165A45);
const kBorder = Color(0xFFD5E3DB);

AppBar accentAppBar({
  required Widget title,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
}) {
  return AppBar(
    title: title,
    actions: actions,
    bottom: bottom,
    backgroundColor: kAccent,
    foregroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    elevation: 0,
  );
}

ShapeBorder cardShape([double radius = 16]) => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: const BorderSide(color: kBorder),
    );