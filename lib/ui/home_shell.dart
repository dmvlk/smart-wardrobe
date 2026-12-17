import 'package:material_ui/material_ui.dart';
import 'add_item/add_item_screen.dart';
import 'app_style.dart';
import 'recommendations/recommendations_screen.dart';
import 'wardrobe/wardrobe_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  int get _barIndex => _tab == 0 ? 0 : 2;

  void _onBarTap(int index) {
    if (index == 1) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AddItemScreen()),
      );
      return;
    }
    setState(() => _tab = index == 0 ? 0 : 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          RecommendationsScreen(),
          WardrobeScreen(),
        ],
      ),
      bottomNavigationBar: AccentBottomBar(
        selectedIndex: _barIndex,
        onTap: _onBarTap,
      ),
    );
  }
}

class _BarItem {
  const _BarItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class AccentBottomBar extends StatelessWidget {
  const AccentBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    _BarItem(Icons.lightbulb_outline, Icons.lightbulb, 'Рекомендации'),
    _BarItem(Icons.add_circle_outline, Icons.add_circle, 'Добавить'),
    _BarItem(Icons.checkroom_outlined, Icons.checkroom, 'Гардероб'),
  ];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kAccent,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Tooltip(
                    message: _items[i].label,
                    child: InkResponse(
                      onTap: () => onTap(i),
                      radius: 40,
                      child: _Destination(
                        item: _items[i],
                        selected: i == selectedIndex,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({required this.item, required this.selected});

  final _BarItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 60,
          height: 32,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            selected ? item.selectedIcon : item.icon,
            color: selected ? kAccent : Colors.white,
          ),
        ),
        if (selected)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              item.label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}