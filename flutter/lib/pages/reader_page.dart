import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

import '../app.dart';
import '../data/database.dart';
import '../data/models.dart';
import '../services/system_bridge.dart';
import '../widgets/category_style.dart';
import '../widgets/prism_app_bar.dart';
import '../widgets/app_glyphs.dart';
import '../widgets/tieba_rich_text.dart';

/// 正文详情：主色容器头卡 + 操作行 + 正文 + 上一篇/下一篇。
///
/// W7 债务清理（方案 §2.3 R7）：`SliverAppBar` 没有 prism 对应物，原实现
/// floating/snap 滚动依赖兼容桥里的 material `Theme`。改用共享 `PrismPageBar`
/// 固定顶栏后整页不再依赖 Material 环境；滚动行为由「顶栏随内容浮动」变为
/// 「顶栏固定」，按方案登记为二期债务，其余头卡/操作/正文逻辑保持不变。
class ReaderPage extends StatefulWidget {
  final int documentId;
  const ReaderPage({super.key, required this.documentId});

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  final _db = AppDatabase.instance;
  Document? _document;
  int? _newerId;
  int? _olderId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load(widget.documentId);
  }

  void _toast(String text) => p.BannerHost.maybeOf(context)?.show(text);

  Future<void> _load(int id) async {
    setState(() => _loading = true);
    final document = await _db.loadDocument(id);
    if (document == null) {
      if (mounted) {
        setState(() => _loading = false);
        _toast('没有找到这条内容');
      }
      return;
    }
    final newer = await _db.adjacentDocumentId(document, true);
    final older = await _db.adjacentDocumentId(document, false);
    if (mounted) {
      setState(() {
        _document = document;
        _newerId = newer;
        _olderId = older;
        _loading = false;
      });
    }
  }

  void _toggleFavorite() {
    final document = _document;
    if (document == null) return;
    AppScope.of(context).favorites.toggle(document.id);
    setState(() {});
  }

  void _copyContent() {
    final document = _document;
    if (document == null) return;
    Clipboard.setData(ClipboardData(text: document.content));
    _toast('扫书内容已复制');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final document = _document;
    final style = document == null ? null : categoryStyleOf(document.category);
    final header = document == null
        ? null
        : categoryHeaderOf(context, document.category);
    final favorite =
        document != null &&
        AppScope.of(context).favorites.contains(document.id);
    return p.PrismScaffold(
      bar: PrismPageBar.of(
        context,
        title: '正文详情',
        leading: PrismPageBar.backButton(context),
        actions: [
          if (document != null)
            p.AppBarActionButton(
              data: p.IconButtonData(
                glyph: favorite ? AppGlyphs.starFilled : AppGlyphs.star,
                onPressed: _toggleFavorite,
                isSelected: favorite,
                tooltip: favorite ? '取消收藏' : '收藏',
              ),
            ),
          if (document != null)
            p.AppBarActionButton(
              data: p.IconButtonData(
                glyph: p.Glyphs.copy,
                onPressed: _copyContent,
                tooltip: '复制正文',
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: p.ActivityIndicator.page())
          : document == null
          ? Center(
              child: Text(
                '内容不存在',
                style: p.AppTextStyle.footnote
                    .of(context)
                    .copyWith(color: scheme.onSurfaceVariant),
              ),
            )
          : Builder(
              builder: (context) => ListView(
                padding: pageListPadding(
                  context,
                  horizontal: 14,
                  top: 8,
                  bottom: 28,
                ),
                children: [
                  p.Card(
                    radius: p.AppCorner.lg,
                    padding: EdgeInsets.zero,
                    inert: true,
                    child: p.Surface(
                      color: header!.background,
                      shape: p.AppShape.all(p.AppCorner.lg),
                      child: Padding(
                        padding: const EdgeInsets.all(17),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                p.TonalChip(
                                  label: document.category,
                                  color: style!.container,
                                  foregroundColor: style.onContainer,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    document.date.isEmpty
                                        ? '日期未知'
                                        : document.date,
                                    style: p.AppTextStyle.footnote
                                        .of(context)
                                        .copyWith(color: header.subText),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 13),
                            Text(
                              document.displayTitle,
                              style: p.AppTextStyle.title2
                                  .of(context, emphasized: true)
                                  .copyWith(height: 1.2, color: header.text),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              document.author.isEmpty
                                  ? '作者/发帖人未知'
                                  : '作者/发帖人  ${document.author}',
                              style: p.AppTextStyle.footnote
                                  .of(context)
                                  .copyWith(color: header.subText),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _ActionButton(
                        icon: favorite ? AppGlyphs.starFilled : AppGlyphs.star,
                        label: favorite ? '已收藏' : '收藏',
                        onTap: _toggleFavorite,
                      ),
                      _ActionButton(
                        icon: p.Glyphs.copy,
                        label: '复制正文',
                        onTap: _copyContent,
                      ),
                      if (document.sourceUrl.startsWith(
                        'https://tieba.baidu.com/p/',
                      ))
                        _ActionButton(
                          icon: AppGlyphs.openInNew,
                          label: '打开原帖',
                          onTap: () => SystemBridge.openUrl(document.sourceUrl),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  p.Card(
                    radius: p.AppCorner.lg,
                    padding: const EdgeInsets.all(17),
                    inert: true,
                    child: SelectableTiebaText(
                      content: document.content,
                      style: p.AppTextStyle.subheadline
                          .of(context)
                          .copyWith(height: 1.65, color: scheme.onSurface),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _NavButton(
                          label: '上一篇',
                          enabled: _olderId != null,
                          onTap: _olderId == null
                              ? null
                              : () => _load(_olderId!),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _NavButton(
                          label: '下一篇',
                          enabled: _newerId != null,
                          onTap: _newerId == null
                              ? null
                              : () => _load(_newerId!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final p.Glyph icon;
  final String label;
  final VoidCallback onTap;
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return p.Card(
      radius: p.AppCorner.lg,
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          p.GlyphIcon(icon, size: 18, color: scheme.primary),
          Flexible(
            child: Text(
              label,
              style: p.AppTextStyle.footnote
                  .of(context, emphasized: true)
                  .copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback? onTap;
  const _NavButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return p.Card(
      radius: p.AppCorner.lg,
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Center(
        child: Text(
          label,
          style: p.AppTextStyle.footnote
              .of(context, emphasized: true)
              .copyWith(
                color: enabled
                    ? scheme.onSurface
                    : scheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
        ),
      ),
    );
  }
}
