import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

import '../../app.dart';
import '../../data/database.dart';
import '../../network/tieba_client.dart';
import '../../network/tieba_import.dart';
import '../../services/secure_store.dart';
import '../../services/system_bridge.dart';
import '../../widgets/prism_app_bar.dart';
import '../../widgets/prism_refresh.dart';
import '../../widgets/tieba_rich_text.dart';
import '../reader_page.dart';
import '../tieba_login_page.dart';
import 'thread_page.dart';
import '../../widgets/app_glyphs.dart';

/// 网络浏览主页（TiebaLite 式）：吧主题列表分页浏览 → 点进帖子页
/// （浏览与导入都在帖子页完成），另保留登录/退出与导入历史。
class TiebaForumPage extends StatefulWidget {
  const TiebaForumPage({super.key});

  @override
  State<TiebaForumPage> createState() => _TiebaForumPageState();
}

class _TiebaForumPageState extends State<TiebaForumPage> {
  static const _forums = ['yy小说吧', '哀伤雪刃'];

  TiebaClient? _client;
  String _forum = _forums.first;

  /// fid 按吧缓存（单字段会在切吧后把旧吧 fid 传给新吧帖子页，
  /// 楼中楼 302002 带错 forum_id）。
  static final Map<String, int> _fidByForum = {};

  int get _forumFid => _fidByForum[_forum] ?? 0;
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;
  final List<ThreadSummary> _threads = [];
  final Set<int> _imported = <int>{};

  /// 每个吧的已加载列表缓存：切回已浏览的吧即时显示（静态持有，
  /// 页面被切走销毁时缓存不丢，避免自动重载）。
  static final Map<String, List<ThreadSummary>> _cache = {};
  static final Map<String, int> _pageByForum = {};
  static final Map<String, bool> _hasMoreByForum = {};

  TiebaClient get client => _client!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_client == null) {
      _client = TiebaClient(
        bduss: SecureStore.get('tieba_bduss'),
        stoken: SecureStore.get('tieba_stoken'),
      );
      _restoreFromCacheOrReload();
    }
  }

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  void _restoreFromCacheOrReload() {
    final cached = _cache[_forum];
    if (cached != null && cached.isNotEmpty) {
      setState(() {
        _threads
          ..clear()
          ..addAll(cached);
        _page = _pageByForum[_forum] ?? 1;
        _hasMore = _hasMoreByForum[_forum] ?? true;
      });
      _refreshImported();
      return;
    }
    // 切到无缓存的吧：先清掉上一个吧的列表——留着会让窗口期内
    // 点击的帖子带错 fname/fid（stale 占位只服务同吧下拉刷新）。
    setState(() {
      _threads.clear();
      _error = null;
    });
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _page = 0;
      _hasMore = true;
      // 保留旧列表占位，加载完成后整体替换（stale-while-revalidate）。
    });
    await _loadMore(force: true);
  }

  Future<void> _loadMore({bool force = false}) async {
    if (_loading || !_hasMore) return;
    final forum = _forum; // 请求归属快照（切吧守卫用）
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await client.requestThreads(forum, _page + 1);
      if (page.fid != 0) _fidByForum[forum] = page.fid;
      // F1 守卫：请求在飞时用户切了吧——响应属于旧吧，整包丢弃，
      // 否则会污染新吧列表、静态缓存与页码（v4.2.3② generation 同款）。
      if (!mounted || forum != _forum) return;
      if (mounted) {
        setState(() {
          _page++;
          if (force) _threads.clear();
          // tid 去重：刷新失败重试 / 翻页回退时防止重复条目。
          final seen = _threads.map((t) => t.tid).toSet();
          for (final thread in page.threads) {
            if (!thread.deleted && !thread.masked && seen.add(thread.tid)) {
              _threads.add(thread);
            }
          }
          _hasMore = page.hasMore;
          _loading = false;
          _cache[forum] = List.of(_threads);
          _pageByForum[forum] = _page;
          _hasMoreByForum[forum] = _hasMore;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
    await _refreshImported();
  }

  Future<void> _refreshImported() async {
    if (_threads.isEmpty) return;
    final db = await AppDatabase.instance.database;
    final tids = _threads.map((t) => t.tid).toList();
    final imported = <int>{};
    // SQLite 单语句默认最多 999 个绑定参数，分批查询。
    const chunkSize = 500;
    for (var start = 0; start < tids.length; start += chunkSize) {
      final chunk = tids.sublist(
        start,
        (start + chunkSize).clamp(0, tids.length),
      );
      final placeholders = List.filled(chunk.length, '?').join(',');
      final rows = await db.rawQuery(
        'SELECT tid FROM network_threads WHERE tid IN ($placeholders)',
        chunk,
      );
      imported.addAll(rows.map((r) => r['tid'] as int));
    }
    if (mounted) {
      setState(() {
        _imported
          ..clear()
          ..addAll(imported);
      });
    }
  }

  Future<void> _showLoginDialog() async {
    final prefs = AppScope.of(context).prefs;
    final banner = p.BannerHost.maybeOf(context);
    final credentials = await Navigator.of(context)
        .push(p.CardPageRoute(builder: (_) => const TiebaLoginPage()));
    if (credentials == null || !mounted) return;
    final (bduss, stoken) = credentials;
    setState(() => _loading = true);
    await SecureStore.set('tieba_bduss', bduss);
    await SecureStore.set('tieba_stoken', stoken);
    _client?.close();
    _client = TiebaClient(bduss: bduss, stoken: stoken);
    String message;
    try {
      // TiebaLite 同款验证：POST /c/s/login（bdusstoken+stoken+sign）。
      final result = await client.verifyLogin();
      if (result.ok) {
        await prefs.setString('tieba_username', result.profile!.name);
        message = '已登录：${result.profile!.name}';
      } else {
        // 服务端明确判凭据无效：回滚，避免"提示失败但 loggedIn=true"。
        message = '登录失败（${result.errorCode} ${result.errorMsg}）';
        await SecureStore.set('tieba_bduss', '');
        await SecureStore.set('tieba_stoken', '');
        await prefs.setString('tieba_username', '');
        await SystemBridge.clearTiebaCookies();
        _client?.close();
        _client = TiebaClient();
      }
    } catch (error) {
      // 网络异常不等于凭据无效（BDUSS/STOKEN 来自真实 cookie）：保留
      // 登录态，仅账号名暂缺。
      await prefs.setString('tieba_username', '');
      message = '登录验证暂不可用（凭据已保存）：$error';
    }
    if (mounted) {
      setState(() => _loading = false);
      await _reload();
      banner?.show(message);
    }
  }

  Future<void> _logout() async {
    final prefs = AppScope.of(context).prefs;
    final banner = p.BannerHost.maybeOf(context);
    final confirmed = await p.showFloatingDialog<bool>(
      context: context,
      child: p.AlertDialog(
        title: '退出贴吧登录',
        actions: [
          p.TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          p.TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('退出登录'),
          ),
        ],
        child: const Text(
          '将清除本机保存的 BDUSS / STOKEN 凭据，'
          '退出后网络浏览以游客身份访问。',
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await SecureStore.set('tieba_bduss', '');
    await SecureStore.set('tieba_stoken', '');
    await prefs.setString('tieba_username', '');
    // 关键：同时清 WebView CookieManager——否则重进登录页会被
    // 残留的 BDUSS cookie 立刻自动"登录回来"（表现为退出失败）。
    await SystemBridge.clearTiebaCookies();
    if (!mounted) return;
    setState(() {
      _client?.close();
      _client = TiebaClient();
    });
    banner?.show('已退出贴吧登录');
  }

  Future<void> _showHistory() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.rawQuery(
      'SELECT n.tid, n.reply_count, n.view_count, n.collected_at, '
      'd.id doc_id, d.title FROM network_threads n '
      'JOIN documents d ON d.id=n.document_id '
      'ORDER BY n.collected_at DESC LIMIT 100',
    );
    if (!mounted) return;
    final scheme = context.colorScheme;
    final outerContext = context;
    await p.showSheet<void>(
      context: context,
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(
            '导入历史（${rows.length} 条）',
            style: p.AppTextStyle.headline.of(context),
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            Text(
              '还没有导入过任何主题',
              style: p.AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: scheme.onSurfaceVariant),
            )
          else
            ...rows.map((row) {
              final collected = row['collected_at'] as String? ?? '';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: p.Card(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(outerContext).push(
                      p.CardPageRoute(
                        builder: (_) =>
                            ReaderPage(documentId: row['doc_id'] as int),
                      ),
                    );
                  },
                  child: p.ListRow(
                    title: Text(
                      row['title'] as String? ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '回复 ${row['reply_count']} · 浏览 ${row['view_count']}'
                      '${collected.isEmpty ? '' : ' · $collected'}',
                      style: p.AppTextStyle.caption2.of(context),
                    ),
                    trailing: p.IconButton(
                      icon: p.GlyphIcon(
                        AppGlyphs.trash,
                        size: 20,
                        color: scheme.error,
                      ),
                      tooltip: '删除导入',
                      onPressed: () async {
                        final confirmed = await p.showFloatingDialog<bool>(
                          context: sheetContext,
                          child: p.AlertDialog(
                            title: '删除导入的主题',
                            destructive: true,
                            actions: [
                              p.TextButton(
                                onPressed: () =>
                                    Navigator.pop(sheetContext, false),
                                child: const Text('取消'),
                              ),
                              p.FilledButton(
                                onPressed: () =>
                                    Navigator.pop(sheetContext, true),
                                child: const Text('删除'),
                              ),
                            ],
                            child: Text('将从本地库删除「${row['title']}」及其书目计数，确定？'),
                          ),
                        );
                        if (confirmed == true) {
                          await deleteImportedThread(db, row['doc_id'] as int);
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                          if (outerContext.mounted) {
                            _showHistory();
                            p.BannerHost.maybeOf(outerContext)?.show('导入已删除');
                          }
                        }
                      },
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
    if (mounted) _refreshImported();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final prefs = AppScope.of(context).prefs;
    final account = prefs.getString('tieba_username') ?? '';
    final loggedIn = SecureStore.get('tieba_bduss').isNotEmpty;
    return p.PrismScaffold(
      bar: PrismPageBar.of(
        context,
        title: '网络浏览',
        actions: [
          p.IconButton(
            onPressed: loggedIn ? _logout : _showLoginDialog,
            icon: p.GlyphIcon(loggedIn ? AppGlyphs.logout : AppGlyphs.login, size: 20),
            tooltip: loggedIn
                ? (account.isEmpty ? '退出登录' : '已登录：$account（点击退出）')
                : '贴吧登录',
          ),
          p.IconButton(
            onPressed: _showHistory,
            icon: const p.GlyphIcon(AppGlyphs.history, size: 20),
            tooltip: '导入历史',
          ),
        ],
      ),
      body: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) {
          // 与其他 dock 页一致：纵向滑动隐藏 dock，横滑（贴吧选择）不触发。
          if (notification.metrics.axis != Axis.vertical) return false;
          if (notification.scrollDelta == null) return false;
          final hidden = AppScope.of(context).dockHidden;
          final delta = notification.scrollDelta!;
          if (delta > 6 && notification.metrics.pixels > 60 && !hidden.value) {
            hidden.value = true;
          } else if (delta < -6 && hidden.value) {
            hidden.value = false;
          }
          return false;
        },
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '点进主题即可完整浏览（含楼中楼与图片）',
                    style: p.AppTextStyle.caption2
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final forum in _forums)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: p.Chip(
                                    label: forum,
                                    selected: _forum == forum,
                                    onPressed: () {
                                      setState(() => _forum = forum);
                                      _restoreFromCacheOrReload();
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_error != null && _threads.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _error!,
                        style: p.AppTextStyle.footnote
                            .of(context)
                            .copyWith(color: scheme.error),
                      ),
                    ),
                  Expanded(
                    child: PrismRefresh(
                      onRefresh: _reload,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.only(
                          bottom: context.bottomInset + 16,
                        ),
                        itemCount: _threads.length + 1,
                        itemBuilder: (context, index) {
                          if (index == _threads.length) {
                            if (!_hasMore && _threads.isNotEmpty) {
                              return const SizedBox.shrink();
                            }
                            if (_threads.isEmpty && !_loading) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 60),
                                child: Center(
                                  child: Text(
                                    _error ?? '下拉即可刷新',
                                    textAlign: TextAlign.center,
                                    style: p.AppTextStyle.footnote
                                        .of(context)
                                        .copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              );
                            }
                            if (_threads.isNotEmpty && !_loading) {
                              // build 期间不能直接 setState：下一帧再翻页。
                              WidgetsBinding.instance.addPostFrameCallback(
                                (_) => _loadMore(),
                              );
                            }
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: p.ActivityIndicator(
                                  size: 22,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          }
                          final thread = _threads[index];
                          final done = _imported.contains(thread.tid);
                          final date = TiebaImporter.networkDate(
                            thread.createTime,
                          );
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: p.Card(
                              onPressed: () async {
                                await Navigator.of(context).push(
                                  p.CardPageRoute(
                                    builder: (_) => TiebaThreadPage(
                                      fname: _forum,
                                      fid: _forumFid,
                                      tid: thread.tid,
                                    ),
                                  ),
                                );
                                // 帖子页内可能刚完成导入：回来即刷新标记。
                                if (mounted) _refreshImported();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              if (thread
                                                  .authorPortrait
                                                  .isNotEmpty) ...[
                                                TiebaAvatar(
                                                  radius: 10,
                                                  portrait:
                                                      thread.authorPortrait,
                                                  name: thread.author,
                                                ),
                                                const SizedBox(width: 6),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  thread.title.isEmpty
                                                      ? '（无标题）'
                                                      : thread.title,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: p.AppTextStyle.footnote
                                                      .of(
                                                        context,
                                                        emphasized: true,
                                                      )
                                                      .copyWith(
                                                        color: done
                                                            ? scheme
                                                                  .onSurfaceVariant
                                                            : scheme.onSurface,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${thread.author} · 回复 ${thread.replyCount} · 浏览 ${thread.viewCount}'
                                            '${date.isEmpty ? '' : ' · $date'}'
                                            '${thread.top ? ' · 置顶' : ''}'
                                            '${done ? ' · 已导入' : ''}',
                                            style: p.AppTextStyle.caption2
                                                .of(context)
                                                .copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
