import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

import '../app.dart';
import '../prefs.dart';
import '../data/database.dart';
import '../data/models.dart';
import '../widgets/document_card.dart';
import '../widgets/prism_app_bar.dart';
import '../widgets/app_glyphs.dart';
import 'reader_page.dart';

/// 收藏与简记：收藏列表 + 简记列表（新建/编辑/删除）。
class CollectionPage extends StatefulWidget {
  const CollectionPage({super.key});

  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _CollectionPageState extends State<CollectionPage> {
  final _db = AppDatabase.instance;
  List<Document> _favorites = const [];
  List<Map<String, Object?>> _notes = const [];
  bool _loading = true;

  Favorites? _favoritesNotifier;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_favoritesNotifier == null) {
      _favoritesNotifier = AppScope.of(context).favorites;
      _favoritesNotifier!.addListener(_reload);
      _reload();
    }
  }

  @override
  void dispose() {
    _favoritesNotifier?.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final ids = AppScope.of(context)
        .favorites
        .ids
        .map(int.tryParse)
        .whereType<int>()
        .toList();
    final favorites = await _db.favoritesDocuments(ids);
    final db = await _db.database;
    final notes = await db.query('user_notes',
        where: 'deleted_at IS NULL',
        orderBy: 'pinned DESC, updated_at DESC',
        limit: 100);
    if (mounted) {
      setState(() {
        _favorites = favorites;
        _notes = notes;
        _loading = false;
      });
    }
  }

  Future<void> _editNote([Map<String, Object?>? note]) async {
    // 历史版本把空标题强存成「未命名」——编辑时还原为空字段，
    // 否则用户删掉保存又变回来（"标题删不掉"）。
    final rawTitle = note?['title'] as String? ?? '';
    final titleController =
        TextEditingController(text: rawTitle == '未命名' ? '' : rawTitle);
    final contentController =
        TextEditingController(text: note?['content'] as String? ?? '');
    final saved = await p.showSheet<bool>(
      context: context,
      builder: (sheetContext) => p.PrismScaffold(
        bar: PrismPageBar.of(sheetContext,
            title: note == null ? '新建简记' : '编辑简记'),
        body: Builder(builder: (sheetContext) => ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            sheetContext.appBarInset + 12,
            16,
            24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          children: [
            p.TextField(
              controller: titleController,
              decoration: const p.InputDecoration(hintText: '标题（可留空）'),
            ),
            const SizedBox(height: 10),
            p.TextField(
              controller: contentController,
              maxLines: 5,
              decoration: const p.InputDecoration(hintText: '内容'),
            ),
            const SizedBox(height: 12),
            p.FilledButton(
              onPressed: () => Navigator.of(sheetContext).pop(true),
              child: const Text('保存'),
            ),
          ],
        )),
      ),
    );
    if (saved != true) return;
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    if (note == null) {
      await db.insert('user_notes', {
        'title': titleController.text.trim(),
        'content': contentController.text,
        'created_at': now,
        'updated_at': now,
        'pinned': 0,
      });
    } else {
      await db.update(
          'user_notes',
          {
            'title': titleController.text.trim(),
            'content': contentController.text,
            'updated_at': now,
          },
          where: 'id=?',
          whereArgs: [note['id']]);
    }
    _reload();
  }

  Future<bool> _confirmDelete([Map<String, Object?>? note]) async {
    final title = (note?['title'] as String? ?? '').trim();
    final confirmed = await p.showFloatingDialog<bool>(
      context: context,
      child: p.AlertDialog(
        title: '删除简记',
        destructive: true,
        actions: [
          p.TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          p.FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
        child: Text(
          title.isEmpty ? '确定删除这条简记？' : '确定删除「$title」的简记？',
        ),
      ),
    );
    return confirmed == true;
  }

  Future<void> _deleteNote(Map<String, Object?> note,
      {bool confirmed = false}) async {
    if (!confirmed && !await _confirmDelete(note)) return;
    final db = await _db.database;
    await db.update(
        'user_notes', {'deleted_at': DateTime.now().toIso8601String()},
        where: 'id=?', whereArgs: [note['id']]);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return p.PrismScaffold(
      bar: PrismPageBar.of(context, title: '收藏与简记'),
      body: Builder(builder: (context) => _loading
          ? const Center(child: p.ActivityIndicator.page())
          : ListView(
              padding: pageListPadding(context, dockInset: true),
              children: [
                Text('${_favorites.length} 条收藏 · ${_notes.length} 条简记',
                    style: p.AppTextStyle.caption2
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('收藏',
                        style: p.AppTextStyle.headline
                            .of(context, emphasized: true)
                            .copyWith(color: scheme.onSurface)),
                    p.FilledButton.icon(
                      onPressed: () => _editNote(),
                      icon: const p.GlyphIcon(AppGlyphs.add, size: 18),
                      label: const Text('新建简记'),
                    ),
                  ],
                ),
                if (_favorites.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text('收藏的扫书会出现在这里',
                        style: p.AppTextStyle.footnote
                            .of(context)
                            .copyWith(color: scheme.onSurfaceVariant)),
                  )
                else
                  ..._favorites.map((d) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: DocumentCard(
                          document: d,
                          onTap: () => Navigator.of(context).push(
                            p.CardPageRoute(
                                builder: (_) => ReaderPage(documentId: d.id)),
                          ),
                        ),
                      )),
                const SizedBox(height: 8),
                Text('简记',
                    style: p.AppTextStyle.headline
                        .of(context, emphasized: true)
                        .copyWith(color: scheme.onSurface)),
                if (_notes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text('还没有简记',
                        style: p.AppTextStyle.footnote
                            .of(context)
                            .copyWith(color: scheme.onSurfaceVariant)),
                  )
                else
                  ..._notes.map((note) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        // prism 无 Dismissible 同类；用 iOS 式长按上下文菜单
                        // （ContextMenuRegion + PopupMenuItem）承载删除，
                        // 确认弹窗逻辑不变。
                        child: p.ContextMenuRegion(
                          key: ValueKey('note-${note['id']}'),
                          menuItems: [
                            p.PopupMenuItem(
                              label: '编辑简记',
                              glyph: p.Glyphs.paste,
                              onPressed: () => _editNote(note),
                            ),
                            p.PopupMenuItem(
                              label: '删除简记',
                              glyph: AppGlyphs.trash,
                              danger: true,
                              onPressed: () => _deleteNote(note),
                            ),
                          ],
                          child: p.Card(
                            radius: p.AppCorner.lg,
                            onPressed: () => _editNote(note),
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: p.ListRow(
                              title: Text(
                                  (note['title'] as String? ?? '').isEmpty
                                      ? '（未命名）'
                                      : note['title'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: (note['title'] as String? ?? '')
                                          .isEmpty
                                      ? p.AppTextStyle.body
                                          .of(context)
                                          .copyWith(color: scheme.onSurfaceVariant)
                                      : null),
                              subtitle: Text(note['content'] as String? ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                              trailing: p.IconButton(
                                icon: p.GlyphIcon(AppGlyphs.trash,
                                    size: 18, color: scheme.error),
                                tooltip: '删除简记',
                                onPressed: () => _deleteNote(note),
                              ),
                            ),
                          ),
                        ),
                      )),
              ],
            )),
    );
  }
}
