import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

import '../../data/database.dart';
import '../../network/tieba_client.dart';
import '../../network/tieba_import.dart';
import '../../services/secure_store.dart';
import '../../services/system_bridge.dart';
import '../../widgets/prism_app_bar.dart';
import '../../widgets/tieba_rich_text.dart';
import 'photo_viewer.dart';
import 'user_page.dart';
import '../../widgets/app_glyphs.dart';

/// 贴吧帖子页：TiebaLite 式楼层流——按页拉取（302001 分页）、楼中楼
/// 展开分页（302002）、图片大图、点击头像/作者查资料，并可一键导入
/// 本地库 / 跳转原帖。
class TiebaThreadPage extends StatefulWidget {
  final String fname;
  final int tid;
  final int fid;

  const TiebaThreadPage({
    super.key,
    required this.fname,
    required this.tid,
    this.fid = 0,
  });

  @override
  State<TiebaThreadPage> createState() => _TiebaThreadPageState();
}

/// 单个楼层的楼中楼展开状态。
class _SubState {
  List<SubPost> posts = [];
  int pn = 0;
  bool hasMore = false;
  bool loading = false;
  String? error;
}

class _TiebaThreadPageState extends State<TiebaThreadPage> {
  late final TiebaClient _client;

  PostsPage? _meta;
  final List<Floor> _floors = [];
  final Set<int> _seenPids = {};
  int _page = 0;
  bool _hasMore = true;
  bool _loadingPage = false;
  String? _error;

  final Map<int, _SubState> _subs = {};
  int _fid = 0;
  final _scrollController = ScrollController();

  bool _importing = false;
  bool _imported = false;

  @override
  void initState() {
    super.initState();
    _client = TiebaClient(
      bduss: SecureStore.get('tieba_bduss'),
      stoken: SecureStore.get('tieba_stoken'),
    );
    _fid = widget.fid;
    _scrollController.addListener(_onScroll);
    _loadNextPage();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _client.close();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels > pos.maxScrollExtent - 480) {
      _loadNextPage();
    }
  }

  Future<void> _loadNextPage() async {
    if (_loadingPage || !_hasMore) return;
    setState(() => _loadingPage = true);
    try {
      // fid 未知时先向列表接口解析一次（302002 楼中楼请求需要）。
      if (_fid == 0) {
        try {
          final page = await _client.requestThreads(widget.fname, 1);
          _fid = page.fid;
        } catch (_) {}
      }
      final result = await _client.requestPosts(widget.tid, _page + 1);
      if (!mounted) return;
      setState(() {
        _page++;
        _meta ??= result;
        for (final floor in result.floors) {
          if (floor.pid != 0 && _seenPids.add(floor.pid)) {
            _floors.add(floor);
          }
        }
        _hasMore = result.hasMore;
        _loadingPage = false;
        _error = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _loadingPage = false;
          _error = error.toString();
        });
      }
    }
  }

  /// 展开/加载更多楼中楼（302002）。
  Future<void> _expandSubs(Floor floor) async {
    final state = _subs.putIfAbsent(floor.pid, () => _SubState());
    if (state.loading) return;
    setState(() => state.loading = true);
    try {
      final result = await _client.fetchSubPosts(
        widget.tid,
        floor.pid,
        state.pn + 1,
        fid: _fid,
      );
      if (!mounted) return;
      final byPid = <int, SubPost>{
        for (final p in state.posts) p.pid: p,
        for (final p in result.posts) p.pid: p,
      };
      state.posts = byPid.values.toList()
        ..sort((a, b) => a.pid.compareTo(b.pid));
      state.pn += 1;
      state.hasMore = result.hasMore;
      state.error = null;
      setState(() => state.loading = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          state.loading = false;
          state.error = error.toString();
        });
      }
    }
  }

  /// 导入本地库：弹层勾选楼层后，按所选楼层构建 CollectedThread 入库
  /// （导入语义 = 主楼楼层串，楼中楼不入库）。
  Future<void> _showFloorPicker() async {
    if (_importing || _imported) return;
    final banner = p.BannerHost.maybeOf(context);
    if (_floors.isEmpty || _meta == null) {
      banner?.show('楼层还在加载，请稍后再试');
      return;
    }
    final meta = _meta!;
    final snapshot = List<Floor>.of(_floors);
    final snapshotHasMore = _hasMore;
    final picked = await p.showSheet<List<Floor>>(
      context: context,
      builder: (_) =>
          _FloorPickerSheet(floors: snapshot, hasMore: snapshotHasMore),
    );
    if (picked == null || picked.isEmpty || !mounted) return;

    final isFullPick = picked.length == snapshot.length;
    if (isFullPick && snapshotHasMore) {
      // 全选且帖子未加载完：自动整帖抓取入库，保证内容完整
      // （导入去重按 tid——入库一次后无法再补，宁可多抓几页）。
      await _importWholeThread();
      return;
    }
    if (!isFullPick) {
      // 部分楼层：tid 级去重使该帖一次性买断，必须明示不可追加。
      final confirmed = await p.showFloatingDialog<bool>(
        context: context,
        child: p.AlertDialog(
          title: '仅导入选中楼层',
          actions: [
            p.TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            p.FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('仍要导入'),
            ),
          ],
          child: Text(
            '将只导入选中的 ${picked.length} 层。贴吧帖子按主题'
            '一次性入库：导入后无法再追加其余楼层（如需重来，先在'
            '「导入历史」中删除该帖）。确定继续？',
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    await _importFloors(picked, meta);
  }

  /// 整帖抓取导入（fetchThread 自动翻页，含未加载楼层）。
  Future<void> _importWholeThread() async {
    setState(() => _importing = true);
    final banner = p.BannerHost.maybeOf(context);
    try {
      final collected = await _client.fetchThread(widget.fname, widget.tid);
      final result = await TiebaImporter(AppDatabase.instance)
          .importThreads([collected]);
      if (mounted) {
        setState(() {
          _importing = false;
          _imported = result.added > 0;
        });
        banner?.show(
          result.added > 0
              ? '已整帖导入本地库（${collected.floors.length} 层）'
              : '未导入（内容过短或已存在）',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _importing = false);
        banner?.show('导入失败：$error');
      }
    }
  }

  Future<void> _importFloors(List<Floor> floors, PostsPage meta) async {
    setState(() => _importing = true);
    final banner = p.BannerHost.maybeOf(context);
    try {
      final collected = CollectedThread(
        widget.fname,
        widget.tid,
        meta.title,
        meta.author,
        meta.createTime,
        meta.replyNum,
        meta.viewNum,
        floors,
      );
      final result = await TiebaImporter(AppDatabase.instance)
          .importThreads([collected]);
      if (mounted) {
        setState(() {
          _importing = false;
          _imported = result.added > 0;
        });
        banner?.show(result.added > 0 ? '已导入本地库' : '未导入（内容过短或已存在）');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _importing = false);
        banner?.show('导入失败：$error');
      }
    }
  }

  void _openUser(int uid, String portrait, String name) {
    Navigator.of(context).push(
      p.CardPageRoute(
        builder: (_) => TiebaUserPage(uid: uid, portrait: portrait, name: name),
      ),
    );
  }

  Widget _buildSubPosts(Floor floor) {
    final scheme = context.colorScheme;
    final state = _subs[floor.pid];
    final shown = state != null && state.posts.isNotEmpty
        ? state.posts
        : floor.subPosts;
    final loadedCount = state?.posts.length ?? floor.subPosts.length;
    final canExpand = floor.subNumber > shown.length;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: p.Surface(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.55),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final sub in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TiebaAvatar(
                        radius: 8,
                        portrait: sub.portrait,
                        name: sub.author,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${sub.author}'
                              '${sub.time > 0 ? ' · ${TiebaImporter.networkDate(sub.time)}' : ''}'
                              '${sub.agree > 0 ? ' · ${sub.agree}赞' : ''}',
                              style: p.AppTextStyle.caption2
                                  .of(context)
                                  .copyWith(color: scheme.onSurfaceVariant),
                            ),
                            SelectableTiebaText(
                              content: sub.text,
                              style: p.AppTextStyle.footnote
                                  .of(context)
                                  .copyWith(
                                    height: 1.5,
                                    color: scheme.onSurface,
                                  ),
                            ),
                            for (final url in sub.images) ...[
                              const SizedBox(height: 4),
                              p.Card(
                                padding: EdgeInsets.zero,
                                onPressed: () => Navigator.of(context).push(
                                  p.FadePageRoute(
                                    builder: (_) => PhotoViewerPage(
                                      urls: sub.images,
                                      initialIndex: sub.images.indexOf(url),
                                    ),
                                  ),
                                ),
                                child: ClipRSuperellipse(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    url,
                                    cacheWidth: 360,
                                    errorBuilder: (context, error, stack) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (state?.error != null)
                Text(
                  '楼中楼加载失败：${state!.error}',
                  style: p.AppTextStyle.caption2
                      .of(context)
                      .copyWith(color: scheme.error),
                ),
              if (state != null && state.loading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: p.ActivityIndicator(
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else if (canExpand || (state?.hasMore ?? false))
                Align(
                  alignment: Alignment.centerLeft,
                  child: p.TextButton(
                    onPressed: () => _expandSubs(floor),
                    child: Text(
                      state == null
                          ? '查看全部 ${floor.subNumber} 条楼中楼'
                          : '加载更多楼中楼（已载 $loadedCount/${floor.subNumber}）',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloor(Floor floor) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: p.Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  p.PressRegion(
                    onTap: () =>
                        _openUser(floor.authorId, floor.portrait, floor.author),
                    child: TiebaAvatar(
                      radius: 11,
                      portrait: floor.portrait,
                      name: floor.author,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: p.PressRegion(
                      onTap: floor.authorId > 0
                          ? () => _openUser(
                              floor.authorId,
                              floor.portrait,
                              floor.author,
                            )
                          : null,
                      child: Text(
                        floor.seq == 1
                            ? floor.author
                            : '${floor.seq}楼 · ${floor.author}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: p.AppTextStyle.footnote
                            .of(context, emphasized: true)
                            .copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                  if (floor.agree > 0)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        p.GlyphIcon(
                          AppGlyphs.thumbUp,
                          size: 13,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${floor.agree}',
                          style: p.AppTextStyle.caption2
                              .of(context)
                              .copyWith(color: scheme.primary),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 6),
              SelectableTiebaText(
                content: floor.text,
                style: p.AppTextStyle.footnote
                    .of(context)
                    .copyWith(height: 1.55, color: scheme.onSurface),
              ),
              for (var i = 0; i < floor.images.length; i++) ...[
                const SizedBox(height: 8),
                p.Card(
                  padding: EdgeInsets.zero,
                  onPressed: () => Navigator.of(context).push(
                    p.FadePageRoute(
                      builder: (_) =>
                          PhotoViewerPage(urls: floor.images, initialIndex: i),
                    ),
                  ),
                  child: ClipRSuperellipse(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      floor.images[i],
                      fit: BoxFit.cover,
                      cacheWidth: 540,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return p.Surface(
                          color: scheme.surfaceContainerHigh,
                          child: SizedBox(
                            height: 160,
                            child: Center(
                              child: p.ActivityIndicator(
                                size: 22,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stack) => p.Surface(
                        color: scheme.surfaceContainerHigh,
                        child: SizedBox(
                          height: 60,
                          child: Center(
                            child: Text(
                              '图片加载失败',
                              style: p.AppTextStyle.caption2
                                  .of(context)
                                  .copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (floor.subNumber > 0) _buildSubPosts(floor),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final meta = _meta;
    final date = meta == null || meta.createTime == 0
        ? ''
        : TiebaImporter.networkDate(meta.createTime);
    return p.PrismScaffold(
      bar: PrismPageBar.of(
        context,
        title: widget.fname,
        leading: PrismPageBar.backButton(context),
        actions: [
          p.IconButton(
            tooltip: _imported
                ? '已导入本地库'
                : _importing
                ? '导入中…'
                : '导入本地库（选择楼层）',
            onPressed: _importing || _imported ? null : _showFloorPicker,
            icon: _importing
                ? p.ActivityIndicator(size: 18)
                : p.GlyphIcon(
                    _imported ? AppGlyphs.checkCircle : AppGlyphs.download,
                    size: 20,
                    color: _imported ? scheme.primary : null,
                  ),
          ),
          p.IconButton(
            tooltip: '打开原帖',
            onPressed: () =>
                SystemBridge.openUrl('https://tieba.baidu.com/p/${widget.tid}'),
            icon: const p.GlyphIcon(AppGlyphs.openInNew, size: 20),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _floors.isEmpty && _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: p.AppTextStyle.footnote
                              .of(context)
                              .copyWith(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        p.OutlinedButton(
                          onPressed: _loadNextPage,
                          child: const Text('重试'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 100),
                    itemCount: _floors.length + (_hasMore ? 2 : 1),
                    itemBuilder: (context, index) {
                      // 首项是楼主信息卡（拿到第一页才有内容可填）。
                      if (index == 0) {
                        if (meta == null) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Center(child: p.ActivityIndicator.page()),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: p.Card(
                            onPressed: () =>
                                _openUser(0, meta.authorPortrait, meta.author),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    meta.title.isEmpty ? '（无标题）' : meta.title,
                                    style: p.AppTextStyle.title3
                                        .of(context, emphasized: true)
                                        .copyWith(
                                          height: 1.25,
                                          color: scheme.onSurface,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      TiebaAvatar(
                                        radius: 11,
                                        portrait: meta.authorPortrait,
                                        name: meta.author,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          '${meta.author} · 回复 ${meta.replyNum}'
                                          ' · 浏览 ${meta.viewNum}'
                                          '${date.isEmpty ? '' : ' · $date'}',
                                          style: p.AppTextStyle.footnote
                                              .of(context)
                                              .copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                      if (index > _floors.length) {
                        // 尾部加载行：触底自动翻页；翻页出错给手动重试。
                        if (_error != null) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Center(
                              child: p.OutlinedButton(
                                onPressed: _loadNextPage,
                                child: const Text('加载失败，点击重试'),
                              ),
                            ),
                          );
                        }
                        if (!_loadingPage) {
                          // build 期间不能直接 setState：下一帧再翻页。
                          WidgetsBinding.instance.addPostFrameCallback(
                            (_) => _loadNextPage(),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Center(
                            child: p.ActivityIndicator(
                              size: 22,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      }
                      return _buildFloor(_floors[index - 1]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// 导入楼层选择弹层：默认全选已加载楼层，可逐层勾选；
/// 帖子未加载完时给出提示（先滚动加载再选）。
class _FloorPickerSheet extends StatefulWidget {
  final List<Floor> floors;
  final bool hasMore;
  const _FloorPickerSheet({required this.floors, required this.hasMore});

  @override
  State<_FloorPickerSheet> createState() => _FloorPickerSheetState();
}

class _FloorPickerSheetState extends State<_FloorPickerSheet> {
  late final Set<int> _picked = widget.floors.map((f) => f.pid).toSet();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.7,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '选择导入楼层（已加载 ${widget.floors.length} 层）',
                    style: p.AppTextStyle.headline.of(context),
                  ),
                ),
                p.TextButton(
                  onPressed: () => setState(() {
                    if (_picked.length == widget.floors.length) {
                      _picked.clear();
                    } else {
                      _picked
                        ..clear()
                        ..addAll(widget.floors.map((f) => f.pid));
                    }
                  }),
                  child: Text(
                    _picked.length == widget.floors.length ? '全不选' : '全选',
                  ),
                ),
              ],
            ),
          ),
          if (widget.hasMore)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '帖子还有未加载楼层：保持全选导入将自动抓取全部楼层',
                  style: p.AppTextStyle.caption2
                      .of(context)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: widget.floors.length,
              itemBuilder: (context, i) {
                final floor = widget.floors[i];
                final summary = floor.text
                    .replaceAll('\n', ' ')
                    .replaceAll('#(', '[')
                    .trim();
                void toggle() => setState(() {
                  _picked.contains(floor.pid)
                      ? _picked.remove(floor.pid)
                      : _picked.add(floor.pid);
                });
                return p.Card(
                  child: p.ListRow(
                    leading: p.Checkbox(
                      value: _picked.contains(floor.pid),
                      onChanged: (_) => toggle(),
                    ),
                    title: p.PressRegion(
                      onTap: toggle,
                      child: Text(
                        floor.seq == 1
                            ? '楼主 · ${floor.author}'
                            : '${floor.seq}楼 · ${floor.author}',
                        style: p.AppTextStyle.subheadline.of(
                          context,
                          emphasized: true,
                        ),
                      ),
                    ),
                    subtitle: Text(
                      summary.length > 42
                          ? '${summary.substring(0, 42)}…'
                          : (summary.isEmpty ? '（图片/表情楼层）' : summary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.AppTextStyle.caption2.of(context),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: SizedBox(
                width: double.infinity,
                child: p.FilledButton.icon(
                  onPressed: _picked.isEmpty
                      ? null
                      : () => Navigator.of(context).pop(
                          widget.floors
                              .where((f) => _picked.contains(f.pid))
                              .toList(),
                        ),
                  icon: const p.GlyphIcon(AppGlyphs.download, size: 18),
                  label: Text('导入选中 ${_picked.length} 层'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
