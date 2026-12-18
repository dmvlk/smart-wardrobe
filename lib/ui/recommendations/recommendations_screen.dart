import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/wardrobe_repository.dart';
import '../../domain/outfit.dart';
import '../../domain/outfit_generator.dart';
import '../app_style.dart';
import '../widgets/outfit_widgets.dart';

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  static const _batch = 4;

  final _generator = OutfitGenerator();
  final _controller = PageController();
  final List<Outfit> _feed = [];
  int _version = -1;
  bool _exhausted = false;
  double _pull = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _reset(WardrobeRepository repo) {
    _feed.clear();
    _exhausted = false;
    _loadMore(repo);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.hasClients) _controller.jumpToPage(0);
    });
  }

  void _loadMore(WardrobeRepository repo) {
    final excluded = {
      ...repo.dislikedKeys,
      ...repo.likedKeys,
      for (final o in _feed) o.key,
    };
    final fresh = _generator.generate(
      items: repo.items,
      styles: repo.styles,
      excludedKeys: excluded,
      count: _batch,
      favoriteColor: repo.favoriteColor,
    );
    _exhausted = fresh.isEmpty;
    _feed.addAll(fresh);
  }

  Future<void> _toggleLike(Outfit outfit) async {
    final repo = context.read<WardrobeRepository>();
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (repo.isLiked(outfit)) {
      await repo.unrate(outfit);
    } else {
      await repo.rate(outfit, liked: true);
      messenger.showSnackBar(
        const SnackBar(content: Text('Образ добавлен в избранное')),
      );
    }
  }

  Future<void> _dislike(Outfit outfit) async {
    final repo = context.read<WardrobeRepository>();
    final messenger = ScaffoldMessenger.of(context);
    await repo.rate(outfit, liked: false);
    if (!mounted) return;
    setState(() => _feed.removeWhere((o) => o.key == outfit.key));
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: const Text('Образ скрыт'),
      action: SnackBarAction(
        label: 'Вернуть',
        onPressed: () => repo.unrate(outfit),
      ),
    ));
  }

  bool _onScroll(ScrollNotification n, WardrobeRepository repo) {
    if (n is OverscrollNotification && n.overscroll > 0) {
      _pull += n.overscroll;
    } else if (n is ScrollEndNotification) {
      final enough = _pull > 60;
      _pull = 0;
      if (enough) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _loadMore(repo));
        });
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<WardrobeRepository>();

    if (_version != repo.generationVersion) {
      _version = repo.generationVersion;
      _reset(repo);
    }

    return Scaffold(
      appBar: accentAppBar(
        title: const Text('Рекомендации'),
        actions: [
          IconButton(
            tooltip: 'Подобрать заново',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _reset(repo)),
          ),
        ],
      ),
      body: _body(repo),
    );
  }

  Widget _body(WardrobeRepository repo) {
    if (repo.items.isEmpty) {
      return const _Message(
        'Добавьте вещи, и здесь появятся образы.\n'
        'Нажмите «+» внизу.',
      );
    }
    if (_feed.isEmpty) {
      return const _Message(
        'Пока не из чего собрать образ.\n'
        'Нужны верх, низ и обувь с одним общим стилем.\n'
        'Скрытые образы можно вернуть в Гардеробе → Дизлайки.',
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (n) => _onScroll(n, repo),
      child: PageView.builder(
        controller: _controller,
        scrollDirection: Axis.vertical,
        physics: const PageScrollPhysics(parent: ClampingScrollPhysics()),
        itemCount: _feed.length + 1,
        itemBuilder: (context, i) {
          if (i == _feed.length) {
            return _LoadMorePage(
              exhausted: _exhausted,
              onLoad: () => setState(() => _loadMore(repo)),
            );
          }
          final outfit = _feed[i];
          return _OutfitPage(
            outfit: outfit,
            liked: repo.isLiked(outfit),
            onLike: () => _toggleLike(outfit),
            onDislike: () => _dislike(outfit),
          );
        },
      ),
    );
  }
}

class _OutfitPage extends StatelessWidget {
  const _OutfitPage({
    required this.outfit,
    required this.liked,
    required this.onLike,
    required this.onDislike,
  });

  final Outfit outfit;
  final bool liked;
  final VoidCallback onLike;
  final VoidCallback onDislike;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: OutfitCollage(outfit: outfit),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDislike,
                  icon: const Icon(Icons.thumb_down_outlined),
                  label: const Text('Не нравится'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onLike,
                  icon: Icon(liked ? Icons.thumb_up : Icons.thumb_up_outlined),
                  label: Text(liked ? 'В избранном' : 'Нравится'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LoadMorePage extends StatelessWidget {
  const _LoadMorePage({required this.exhausted, required this.onLoad});

  final bool exhausted;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.keyboard_double_arrow_up,
                size: 40, color: kAccent),
            const SizedBox(height: 12),
            Text(
              exhausted
                  ? 'Новых образов пока нет.\n'
                      'Добавьте вещи или верните образы из дизлайков.'
                  : 'Это все образы на сейчас.\n'
                      'Потяните вверх, чтобы загрузить ещё.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onLoad,
              child: const Text('Загрузить ещё'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, textAlign: TextAlign.center),
        ),
      );
}