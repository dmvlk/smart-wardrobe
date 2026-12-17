import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/wardrobe_repository.dart';
import '../../domain/category.dart';
import '../app_style.dart';

class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  Uint8List? _photo;
  bool _secondStep = false;
  Category? _category;
  final Set<String> _styleIds = {};
  bool _saving = false;

  Future<void> _choosePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Галерея'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Камера'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker()
        .pickImage(source: source, maxWidth: 1600, imageQuality: 90);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() => _photo = bytes);
  }

  void _selectCategory(Category c) {
    setState(() {
      if (_category != null) _styleIds.removeAll(_category!.autoStyleIds);
      _category = c;
      _styleIds.addAll(c.autoStyleIds);
    });
  }

  Future<void> _addCustomStyle() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новый стиль'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Название стиля'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Создать'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    final style = await context.read<WardrobeRepository>().addStyle(name);
    if (!mounted) return;
    setState(() => _styleIds.add(style.id));
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_category == null || _styleIds.isEmpty) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Выберите тип вещи и хотя бы один стиль'),
      ));
      return;
    }
    final repo = context.read<WardrobeRepository>();
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await repo.addItem(
        photo: _photo!,
        category: _category!,
        styleIds: Set.of(_styleIds),
      );
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Вещь добавлена')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: accentAppBar(title: const Text('Новая вещь')),
      body: _saving
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Вырезаем фон...'),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: _secondStep ? _stepTwo() : _stepOne(),
            ),
    );
  }

  List<Widget> _stepOne() {
    return [
      InkWell(
        onTap: _choosePhoto,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 320,
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(16),
          ),
          child: _photo == null
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined, size: 48),
                    SizedBox(height: 8),
                    Text('Нажмите, чтобы выбрать фото'),
                  ],
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(_photo!, fit: BoxFit.contain),
                ),
        ),
      ),
      const SizedBox(height: 16),
      const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Старайтесь фотографировать вещи на однородном фоне '
              'и при хорошем освещении.',
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed:
            _photo == null ? null : () => setState(() => _secondStep = true),
        child: const Text('Далее'),
      ),
    ];
  }

  List<Widget> _stepTwo() {
    final repo = context.watch<WardrobeRepository>();
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return [
      SizedBox(
        height: 160,
        child: Image.memory(_photo!, fit: BoxFit.contain),
      ),
      const SizedBox(height: 16),
      Text('Тип вещи', style: titleStyle),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final c in Category.values)
            ChoiceChip(
              label: Text(c.title),
              selected: _category == c,
              onSelected: (_) => _selectCategory(c),
            ),
        ],
      ),
      const SizedBox(height: 16),
      Text('Стиль', style: titleStyle),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final s in repo.styles)
            FilterChip(
              label: Text(s.name),
              selected: _styleIds.contains(s.id),
              onSelected: (on) => setState(
                () => on ? _styleIds.add(s.id) : _styleIds.remove(s.id),
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('Свой стиль'),
            onPressed: _addCustomStyle,
          ),
        ],
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() => _secondStep = false),
              child: const Text('Назад'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: _save,
              child: const Text('Сохранить'),
            ),
          ),
        ],
      ),
    ];
  }
}