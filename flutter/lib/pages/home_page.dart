import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

import '../app.dart';
import '../data/database.dart';
import '../services/system_bridge.dart';
import '../widgets/category_style.dart';
import '../widgets/prism_app_bar.dart';
import '../widgets/app_glyphs.dart';
import 'search_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

/// 功能入口卡片：图标 + 标题 + 说明，点击进入对应页面。
class _ActionCard extends StatelessWidget {
  final p.Glyph icon;
  final Color iconColor;
  final String title;
  final String desc;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.desc,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: p.Card(
          onPressed: onTap,
          radius: p.AppCorner.lg,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 32,
                child: p.Surface(
                  color: iconColor.withValues(alpha: 0.14),
                  shape: p.AppShape.all(10),
                  child: Center(
                    child: p.GlyphIcon(icon, size: 20, color: iconColor),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: p.AppTextStyle.subheadline
                          .of(context, emphasized: true)
                          .copyWith(color: scheme.onSurface),
                    ),
                    Text(
                      desc,
                      style: p.AppTextStyle.caption2
                          .of(context)
                          .copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 分类直达贴纸：保留每种分类自己的底色与图标。
class _CategoryTile extends StatelessWidget {
  final String name;
  final int count;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.name,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = categoryStyleOf(name);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: p.PressSurface(
          fill: style.container,
          shape: p.AppShape.all(16),
          onPressed: onTap,
          childFills: true,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              p.GlyphIcon(style.icon, size: 20, color: style.onContainer),
              const SizedBox(height: 4),
              Text(
                name,
                style: p.AppTextStyle.subheadline
                    .of(context, emphasized: true)
                    .copyWith(color: style.onContainer),
              ),
              Text(
                '$count 条',
                style: p.AppTextStyle.caption2
                    .of(context)
                    .copyWith(color: style.onContainer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 首页只滚动一层；卡片高度由内容决定，宽度不足时减少列数。
class _HomeGrid extends StatelessWidget {
  const _HomeGrid({
    required this.columns,
    required this.minWidth,
    required this.children,
  });

  final int columns;
  final double minWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = 8.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(15) / 15;
        final scaledWidth = minWidth * textScale.clamp(1.0, double.infinity);
        final count = ((constraints.maxWidth + gap) / (scaledWidth + gap))
            .floor()
            .clamp(1, columns);
        final width = (constraints.maxWidth - (count - 1) * gap) / count;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

class _HomePageState extends State<HomePage> {
  final _db = AppDatabase.instance;
  bool _dbPreparing = false;
  String _prepareStatus = '';
  int _docs = 0;
  int _books = 0;
  int _sources = 0;
  List<Map<String, Object?>> _categories = const [];
  String _versionLabel = 'v4';

  late final void Function(String) _statusListener;

  @override
  void initState() {
    super.initState();
    _statusListener = (message) {
      if (mounted) setState(() => _prepareStatus = message);
    };
    _db.onStatus(_statusListener);
    _load();
    SystemBridge.appVersion().then((info) {
      if (mounted && info != null) {
        setState(() => _versionLabel = 'v${info['version']}');
      }
    });
  }

  @override
  void dispose() {
    _db.removeStatusListener(_statusListener);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _dbPreparing = true);
    try {
      final stats = await Future.wait([
        _db.documentCount(),
        _db.bookCount(),
        _db.sourceCount(),
      ]);
      final docs = stats[0];
      final books = stats[1];
      final sources = stats[2];
      final categories = await _db.categoriesWithCounts();
      if (mounted) {
        setState(() {
          _docs = docs;
          _books = books;
          _sources = sources;
          _categories = categories;
          _dbPreparing = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _dbPreparing = false;
          _prepareStatus = '数据库出错：$error';
        });
      }
    }
  }

  void _gotoTab(int index) {
    final scope = AppScope.of(context);
    scope.dockHidden.value = false;
    scope.tabIndex.value = index;
  }

  void _openSearch() {
    Navigator.of(context)
        .push(p.CardPageRoute(builder: (_) => const SearchPage()));
  }

  /// 首页分类入口：跳转书库-分类浏览并选中该分类。
  void _jumpCategory(String name) {
    AppScope.of(context).browseJump.value = name;
    _gotoTab(1);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return p.PrismScaffold(
      bar: PrismPageBar.of(context, title: '扫书新典'),
      body: Builder(
        builder: (context) {
          if (_dbPreparing) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const p.ActivityIndicator.page(),
                  const SizedBox(height: 16),
                  Text(
                    _prepareStatus.isEmpty ? '正在准备数据…' : _prepareStatus,
                    style: p.AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            );
          }
          return ListView(
            padding: pageListPadding(context, dockInset: true),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  p.TonalChip(
                    label: _versionLabel,
                    color: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                  ),
                  Text(
                    '$_docs 条内容 · $_books 本书名 · $_sources 条来源',
                    style: p.AppTextStyle.caption2
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              p.Card(
                onPressed: _openSearch,
                radius: p.AppCorner.xl,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    p.GlyphIcon(
                      p.Glyphs.search,
                      size: 22,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '搜索书名、作者或正文',
                        style: p.AppTextStyle.subheadline
                            .of(context)
                            .copyWith(color: scheme.onSurface),
                      ),
                    ),
                    p.TonalChip(
                      label: '搜索',
                      color: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '板块直达',
                style: p.AppTextStyle.subheadline
                    .of(context, emphasized: true)
                    .copyWith(color: scheme.onSurface),
              ),
              const SizedBox(height: 8),
              _HomeGrid(
                columns: 3,
                minWidth: 96,
                children: [
                  for (final entry in _categories)
                    _CategoryTile(
                      name: (entry['category'] ?? '') as String,
                      count: (entry['c'] as int? ?? 0),
                      onTap: () =>
                          _jumpCategory((entry['category'] ?? '') as String),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '功能入口',
                style: p.AppTextStyle.subheadline
                    .of(context, emphasized: true)
                    .copyWith(color: scheme.onSurface),
              ),
              const SizedBox(height: 8),
              _HomeGrid(
                columns: 2,
                minWidth: 160,
                children: [
                  _ActionCard(
                    icon: AppGlyphs.globe,
                    iconColor: const Color(0xFF4477E0),
                    title: '网络浏览',
                    desc: '贴吧抓取导入',
                    onTap: () => _gotoTab(2),
                  ),
                  _ActionCard(
                    icon: AppGlyphs.dictionary,
                    iconColor: const Color(0xFF7E57C2),
                    title: '名词解释',
                    desc: '扫书黑话词典',
                    onTap: () {
                      AppScope.of(context).browseJump.value = '__glossary__';
                      _gotoTab(1);
                    },
                  ),
                  _ActionCard(
                    icon: AppGlyphs.star,
                    iconColor: const Color(0xFFA66A2E),
                    title: '收藏与简记',
                    desc: '星标与笔记',
                    onTap: () => _gotoTab(3),
                  ),
                  _ActionCard(
                    icon: AppGlyphs.database,
                    iconColor: const Color(0xFF009688),
                    title: '配置',
                    desc: '主题 · 备份 · 更新',
                    onTap: () => _gotoTab(4),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
