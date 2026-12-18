import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../domain/category.dart';
import '../domain/color_stats.dart';
import '../domain/item.dart';
import '../domain/named_color.dart';
import '../domain/outfit.dart';
import '../domain/style.dart';
import '../services/background_remover.dart';
import '../services/color_extractor.dart';

class _Feedback {
  _Feedback(this.key, this.liked, this.itemIds);
  final String key;
  final bool liked;
  final List<String> itemIds;
}

class PreparedPhoto {
  const PreparedPhoto(this.cutout, this.color);
  final Uint8List cutout;
  final NamedColor color;
}

const _dbVersion = 3;

Future<void> _createCoreTables(Database db) async {
  await db.execute('CREATE TABLE items('
      'id TEXT PRIMARY KEY, category TEXT NOT NULL, '
      'original_file TEXT NOT NULL, cutout_file TEXT NOT NULL, '
      'created_at INTEGER NOT NULL, color TEXT)');

  await db.execute('CREATE TABLE styles('
      'id TEXT PRIMARY KEY, name TEXT NOT NULL, '
      'is_built_in INTEGER NOT NULL)');
}

Future<void> _createLinkTables(Database db) async {
  await db.execute('CREATE TABLE item_styles('
      'item_id TEXT NOT NULL REFERENCES items(id) ON DELETE CASCADE, '
      'style_id TEXT NOT NULL REFERENCES styles(id) ON DELETE CASCADE, '
      'PRIMARY KEY(item_id, style_id))');
      
  await db.execute('CREATE TABLE outfit_feedback('
      'outfit_key TEXT PRIMARY KEY, '
      "verdict TEXT NOT NULL CHECK(verdict IN ('liked', 'disliked')))");
      
  await db.execute('CREATE TABLE outfit_feedback_items('
      'outfit_key TEXT NOT NULL '
      'REFERENCES outfit_feedback(outfit_key) ON DELETE CASCADE, '
      'item_id TEXT NOT NULL REFERENCES items(id) ON DELETE CASCADE, '
      'PRIMARY KEY(outfit_key, item_id))');
}

Future<void> _migrateTo2(Database db) async {
  await db.execute('ALTER TABLE item_styles RENAME TO item_styles_v1');

  await db.execute('ALTER TABLE outfit_feedback RENAME TO outfit_feedback_v1');

  await _createLinkTables(db);

  await db.execute('INSERT INTO item_styles(item_id, style_id) '
      'SELECT item_id, style_id FROM item_styles_v1 '
      'WHERE item_id IN (SELECT id FROM items) '
      'AND style_id IN (SELECT id FROM styles)');

  final existing = {
    for (final r in await db.query('items', columns: ['id'])) r['id'] as String,
  };
  for (final r in await db.query('outfit_feedback_v1')) {
    final ids = (r['item_ids'] as String).split('|');

    if (!ids.every(existing.contains)) continue;
    await db.insert('outfit_feedback', {
      'outfit_key': r['outfit_key'],
      'verdict': r['verdict'],
    });
    for (final id in ids) {
      await db.insert('outfit_feedback_items', {
        'outfit_key': r['outfit_key'],
        'item_id': id,
      });
    }
  }

  await db.execute('DROP TABLE item_styles_v1');

  await db.execute('DROP TABLE outfit_feedback_v1');
}
class WardrobeRepository extends ChangeNotifier {
  WardrobeRepository._(this._db, this._dir, this._remover, this._extractor);

  final Database _db;
  final Directory _dir;
  final BackgroundRemover _remover;
  final ColorExtractor _extractor;

  List<Item> items = [];
  List<Style> styles = [];
  final List<_Feedback> _feedback = [];

  int generationVersion = 0;

  static Future<WardrobeRepository> open() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'items'));
    await dir.create(recursive: true);

    final db = await openDatabase(
      p.join(docs.path, 'wardrobe.db'),
      version: _dbVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createCoreTables(db);
        await _createLinkTables(db);
        for (final s in Style.builtIn) {
          await db.insert('styles', {
            'id': s.id,
            'name': s.name,
            'is_built_in': 1,
          });
        }
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _migrateTo2(db);
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE items ADD COLUMN color TEXT');
        }
      },
    );

    final repo = WardrobeRepository._(
      db,
      dir,
      const ColorBackgroundRemover(),
      const KMeansColorExtractor(),
    );
    await repo._load();
    return repo;
  }

  Future<void> _load() async {
    final styleRows =
        await _db.query('styles', orderBy: 'is_built_in DESC, rowid');
    styles = [
      for (final r in styleRows)
        Style(
          id: r['id'] as String,
          name: r['name'] as String,
          isBuiltIn: (r['is_built_in'] as int) == 1,
        ),
    ];

    final links = <String, Set<String>>{};
    for (final r in await _db.query('item_styles')) {
      links
          .putIfAbsent(r['item_id'] as String, () => {})
          .add(r['style_id'] as String);
    }

    final itemRows = await _db.query('items', orderBy: 'created_at DESC');
    final loaded = <Item>[];
    for (final r in itemRows) {
      final id = r['id'] as String;
      var color = NamedColor.fromName(r['color'] as String?);
      if (color == null) {

        color = await _detectSavedColor(r['cutout_file'] as String);
        await _db.update(
          'items',
          {'color': color.name},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      loaded.add(Item(
        id: id,
        category: Category.values.byName(r['category'] as String),
        originalFile: r['original_file'] as String,
        cutoutFile: r['cutout_file'] as String,
        styleIds: links[id] ?? {},
        color: color,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
      ));
    }
    items = loaded;

    final feedbackItems = <String, List<String>>{};
    for (final r in await _db.query('outfit_feedback_items')) {
      feedbackItems
          .putIfAbsent(r['outfit_key'] as String, () => [])
          .add(r['item_id'] as String);
    }

    _feedback.clear();
    for (final r in await _db.query('outfit_feedback', orderBy: 'rowid DESC')) {
      final key = r['outfit_key'] as String;
      _feedback.add(_Feedback(
        key,
        r['verdict'] == 'liked',
        feedbackItems[key] ?? [],
      ));
    }
  }

  Future<NamedColor> _detectSavedColor(String cutoutFileName) async {
    try {
      final bytes = await File(p.join(_dir.path, cutoutFileName)).readAsBytes();
      return await _extractor.dominantColor(bytes);
    } catch (_) {
      return NamedColor.gray;
    }
  }

  File cutoutFile(Item item) => File(p.join(_dir.path, item.cutoutFile));

  // вещи
  Future<PreparedPhoto> prepare(Uint8List photo) async {
    final cutout = await _remover.remove(photo);
    NamedColor color;
    try {
      color = await _extractor.dominantColor(cutout);
    } catch (_) {
      color = NamedColor.gray;
    }
    return PreparedPhoto(cutout, color);
  }

  Future<Item> addItem({
    required Uint8List photo,
    required Uint8List cutout,
    required Category category,
    required Set<String> styleIds,
    required NamedColor color,
  }) async {
    final id = const Uuid().v4();
    final originalFile = '$id-original';
    final cutoutFileName = '$id.png';
    await File(p.join(_dir.path, originalFile)).writeAsBytes(photo);
    await File(p.join(_dir.path, cutoutFileName)).writeAsBytes(cutout);

    final item = Item(
      id: id,
      category: category,
      originalFile: originalFile,
      cutoutFile: cutoutFileName,
      styleIds: styleIds,
      color: color,
      createdAt: DateTime.now(),
    );
    await _db.transaction((txn) async {
      await txn.insert('items', {
        'id': id,
        'category': category.name,
        'original_file': originalFile,
        'cutout_file': cutoutFileName,
        'created_at': item.createdAt.millisecondsSinceEpoch,
        'color': color.name,
      });
      for (final s in styleIds) {
        await txn.insert('item_styles', {'item_id': id, 'style_id': s});
      }
    });

    items.insert(0, item);
    generationVersion++;
    notifyListeners();
    return item;
  }

  Future<void> setColor(Item item, NamedColor color) async {
    await _db.update(
      'items',
      {'color': color.name},
      where: 'id = ?',
      whereArgs: [item.id],
    );
    final i = items.indexWhere((x) => x.id == item.id);
    if (i >= 0) items[i] = items[i].copyWith(color: color);
    generationVersion++;
    notifyListeners();
  }

  Future<void> deleteItem(Item item) async {    
    await _db.transaction((txn) async {
      
      await txn.rawDelete(
        'DELETE FROM outfit_feedback WHERE outfit_key IN '
        '(SELECT outfit_key FROM outfit_feedback_items WHERE item_id = ?)',
        [item.id],
      );

      await txn.delete('items', where: 'id = ?', whereArgs: [item.id]);
    });
    for (final name in [item.originalFile, item.cutoutFile]) {
      final file = File(p.join(_dir.path, name));
      if (await file.exists()) await file.delete();
    }
    items.removeWhere((i) => i.id == item.id);
    _feedback.removeWhere((f) => f.itemIds.contains(item.id));
    generationVersion++;
    notifyListeners();
  }

  //стили
  Future<Style> addStyle(String name) async {
    final style = Style(id: 'custom_${const Uuid().v4()}', name: name);
    await _db.insert('styles', {
      'id': style.id,
      'name': style.name,
      'is_built_in': 0,
    });
    styles = [...styles, style];
    notifyListeners();
    return style;
  }

  //лайки и дизлайки
  Set<String> get dislikedKeys =>
      {for (final f in _feedback.where((f) => !f.liked)) f.key};

  Set<String> get likedKeys =>
      {for (final f in _feedback.where((f) => f.liked)) f.key};

  bool isLiked(Outfit outfit) =>
      _feedback.any((f) => f.key == outfit.key && f.liked);

  List<Outfit> get favorites => _outfitsWhere(liked: true);
  List<Outfit> get disliked => _outfitsWhere(liked: false);

  ColorStats get colorStats => ColorStats.of(favorites);

  NamedColor? get favoriteColor => colorStats.favorite;

  List<Outfit> _outfitsWhere({required bool liked}) {
    final byId = {for (final i in items) i.id: i};
    final result = <Outfit>[];
    for (final f in _feedback.where((f) => f.liked == liked)) {
      final found = f.itemIds.map((id) => byId[id]).whereType<Item>().toList();
      if (found.length == f.itemIds.length) result.add(Outfit(found));
    }
    return result;
  }

  Future<void> rate(Outfit outfit, {required bool liked}) async {
    final fb = _Feedback(
      outfit.key,
      liked,
      outfit.items.map((i) => i.id).toList(),
    );
    await _db.transaction((txn) async {
      await txn.delete(
        'outfit_feedback',
        where: 'outfit_key = ?',
        whereArgs: [fb.key],
      );
      await txn.insert('outfit_feedback', {
        'outfit_key': fb.key,
        'verdict': liked ? 'liked' : 'disliked',
      });
      for (final id in fb.itemIds) {
        await txn.insert('outfit_feedback_items', {
          'outfit_key': fb.key,
          'item_id': id,
        });
      }
    });
    _feedback.removeWhere((f) => f.key == fb.key);
    _feedback.insert(0, fb);
    notifyListeners();
  }

  Future<void> unrate(Outfit outfit) async {
    await _db.delete(
      'outfit_feedback',
      where: 'outfit_key = ?',
      whereArgs: [outfit.key],
    );
    _feedback.removeWhere((f) => f.key == outfit.key);
    notifyListeners();
  }
}