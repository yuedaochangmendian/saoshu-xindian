import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;
import 'package:flutter/services.dart' show rootBundle;

import '../widgets/app_filter_chip.dart';
import '../widgets/prism_app_bar.dart';

/// 名词解释：随包 glossary_terms.json（扫书宝典 2022 新版，按名词/雷点分类）。
class GlossarySection extends StatefulWidget {
  const GlossarySection({super.key});

  @override
  State<GlossarySection> createState() => _GlossarySectionState();
}

class _GlossaryEntry {
  final String term;
  final String category;
  final String explanation;
  const _GlossaryEntry(this.term, this.category, this.explanation);
}

class _GlossarySectionState extends State<GlossarySection> {
  List<_GlossaryEntry> _all = const [];
  List<_GlossaryEntry> _filtered = const [];
  String _categoryFilter = '全部';
  String _query = '';
  bool _loading = true;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString('assets/glossary_terms.json');
      final decoded = jsonDecode(raw) as Map<String, Object?>;
      final terms = (decoded['terms'] as List? ?? const []);
      final entries = terms
          .map(
            (e) => _GlossaryEntry(
              (e as Map)['term'] as String? ?? '',
              e['category'] as String? ?? '名词',
              e['explanation'] as String? ?? '',
            ),
          )
          .toList();
      if (mounted) {
        setState(() {
          _all = entries;
          _filtered = entries;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = '加载名词解释失败：$error';
          _loading = false;
        });
      }
    }
  }

  void _onQueryChanged(String query) {
    // 防抖：停止输入 200ms 后才重建列表，避免搜索时逐字符跳动错位。
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      _query = query.trim();
      _applyFilter();
    });
  }

  void _applyFilter() {
    final q = _query.toLowerCase();
    setState(() {
      _filtered = _all.where((e) {
        if (_categoryFilter != '全部' && e.category != _categoryFilter) {
          return false;
        }
        if (q.isEmpty) return true;
        return e.term.toLowerCase().contains(q) ||
            e.explanation.toLowerCase().contains(q);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    if (_loading) {
      return const Center(child: p.ActivityIndicator.page());
    }
    if (_error != null) {
      return Text(
        _error!,
        style: p.AppTextStyle.footnote
            .of(context)
            .copyWith(color: scheme.onSurfaceVariant),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        p.SearchField(hintText: '搜索名词或释义', onChanged: _onQueryChanged),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final cat in const ['全部', '名词', '雷点'])
              AppFilterChip(
                label: cat,
                selected: _categoryFilter == cat,
                onPressed: () {
                  _categoryFilter = cat;
                  _applyFilter();
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _filtered.isEmpty
              ? Center(
                  child: Text(
                    '没有匹配的词条',
                    style: p.AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                )
              : ListView.builder(
                  padding: pageListPadding(
                    context,
                    dockInset: true,
                    belowBar: true,
                    horizontal: 0,
                    top: 4,
                  ),
                  itemCount: _filtered.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _GlossaryTile(entry: _filtered[index]),
                  ),
                ),
        ),
      ],
    );
  }
}

/// 单个词条：Prism 卡片 + 展开动画。
///
/// 原实现是逐条 ExpansionTile；方案 R8 要求离开 Material 的 ExpansionTile，
/// 但 SliverCollapsibleSection 只折叠整组，无法保留「逐条展开/收起」语义，
/// 因此这里用 p.Card + AnimatedSize 做逐条折叠（数据/筛选逻辑完全不变）。
class _GlossaryTile extends StatefulWidget {
  final _GlossaryEntry entry;

  const _GlossaryTile({required this.entry});

  @override
  State<_GlossaryTile> createState() => _GlossaryTileState();
}

class _GlossaryTileState extends State<_GlossaryTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final entry = widget.entry;
    return p.Card(
      onPressed: () => setState(() => _expanded = !_expanded),
      radius: p.AppCorner.lg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          p.ListRow(
            padding: EdgeInsets.zero,
            title: Text(
              entry.term,
              overflow: TextOverflow.ellipsis,
              style: p.AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: scheme.onSurface),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.category,
                  style: p.AppTextStyle.caption2
                      .of(context)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(width: 6),
                p.GlyphIcon(
                  _expanded ? p.Glyphs.chevronDown : p.Glyphs.chevronForward,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: context.motionDuration(const Duration(milliseconds: 200)),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4),
                    child: Text(
                      entry.explanation,
                      style: p.AppTextStyle.footnote
                          .of(context)
                          .copyWith(
                            height: 1.55,
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
