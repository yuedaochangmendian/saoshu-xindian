import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

import '../app.dart';
import '../services/backup_service.dart';
import '../services/secure_store.dart';
import '../services/system_bridge.dart';
import '../services/update_service.dart';
import '../services/webdav_client.dart';
import '../data/database.dart';
import '../theme.dart';
import '../widgets/prism_app_bar.dart';
import '../widgets/app_glyphs.dart';
import '../widgets/config_section.dart';

/// 配置页（FlClash 式布局）：InfoHeader 小节 + 分组行，全部平铺不折叠。
///
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _db = AppDatabase.instance;
  int _docs = 0;
  int _books = 0;
  int _sources = 0;
  String _appVersionLabel = '';

  @override
  void initState() {
    super.initState();
    _loadStats();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await SystemBridge.appVersion();
    if (mounted) {
      setState(() {
        final version = info?['version'] as String? ?? '';
        _appVersionLabel = version.isEmpty ? 'v4.1' : 'v$version';
      });
    }
  }

  Future<void> _loadStats() async {
    final docs = await _db.documentCount();
    final books = await _db.bookCount();
    final sources = await _db.sourceCount();
    if (mounted) {
      setState(() {
        _docs = docs;
        _books = books;
        _sources = sources;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return p.PrismScaffold(
      bar: PrismPageBar.of(context, title: '配置'),
      body: Builder(
        builder: (context) => ListView(
          padding: pageListPadding(context, dockInset: true),
          children: [
            Text(
              '$_docs 条内容 · $_books 本书名 · $_sources 条来源',
              style: p.AppTextStyle.caption2
                  .of(context)
                  .copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            // FlClash 式：每个小节 InfoHeader + 一组分组行，全部平铺。
            // FlClash 同款外观卡片：主题色板 → 色彩风格 → 液态玻璃 → 导航栏 → 震动。
            const _AppearanceSection(),
            const SizedBox(height: 20),
            ConfigSection(
              label: '桌面图标',
              glyph: AppGlyphs.imageAdd,
              rows: const [_IconRows()],
            ),
            const SizedBox(height: 20),
            ConfigSection(
              label: '数据与备份',
              glyph: AppGlyphs.database,
              rows: const [_BackupRows()],
            ),
            const SizedBox(height: 20),
            ConfigSection(
              label: '关于与更新',
              glyph: AppGlyphs.systemUpdate,
              rows: [
                ConfigRow(
                  glyph: AppGlyphs.bookOpen,
                  title: Text('扫书新典 $_appVersionLabel'),
                  subtitle: const Text('离线扫书资料阅读器（Flutter 版）'),
                ),
                const _UpdateRows(),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

}

class _BackupRows extends StatefulWidget {
  const _BackupRows();

  @override
  State<_BackupRows> createState() => _BackupRowsState();
}

class _BackupRowsState extends State<_BackupRows> {
  bool _busy = false;
  String _status = '';

  void _toast(String message) => p.BannerHost.maybeOf(context)?.show(message);

  /// 恢复备份后把 prefs 里的全局设置同步到内存状态（收藏、主题、震动）。
  void _syncAfterRestore(AppScope scope) {
    scope.favorites.reload();
    scope.setHaptic(scope.prefs.getBool('haptic_enabled') ?? false);
    scope.changeTheme(scope.prefs.getString('theme_id') ?? 'teal');
  }

  Future<void> _run(Future<String> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final message = await action();
      if (mounted) {
        setState(() {
          _busy = false;
          _status = message;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        _toast('失败：$error');
      }
    }
  }

  Future<void> _localBackup() => _run(() async {
    final scope = AppScope.of(context);
    final db = await AppDatabase.instance.database;
    final (path, publicPath) = await BackupService.createLocalBackup(
      scope.prefs,
      db,
    );
    return publicPath == null ? '已备份到 $path' : '已备份：$path\n公共目录：$publicPath';
  });

  Future<void> _localRestore() async {
    final scope = AppScope.of(context);
    final files = await BackupService.listLocalBackups();
    if (!mounted) return;
    if (files.isEmpty) {
      _toast('暂无本地备份文件');
      return;
    }
    final selected = await p.showSheet<File>(
      context: context,
      builder: (sheetContext) => p.PrismScaffold(
        bar: PrismPageBar.of(sheetContext, title: '选择要恢复的备份'),
        body: Builder(
          builder: (sheetContext) => ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              sheetContext.appBarInset + 12,
              16,
              24,
            ),
            children: [
              for (final file in files)
                p.Card(
                  onPressed: () => Navigator.of(sheetContext).pop(file),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: p.ListRow(
                    leading: const p.GlyphIcon(AppGlyphs.restore),
                    title: Text(
                      file.uri.pathSegments.last,
                      style: p.AppTextStyle.subheadline.of(sheetContext),
                    ),
                    subtitle: Text(
                      BackupService.summaryLabel(file),
                      style: p.AppTextStyle.caption2.of(sheetContext),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    final db = await AppDatabase.instance.database;
    await _run(() async {
      final summary = await BackupService.restoreFromContent(
        await selected.readAsString(),
        scope.prefs,
        db,
      );
      _syncAfterRestore(scope);
      return '恢复完成：收藏 ${summary['favorites']} 条，简记 ${summary['notesAdded']} 条，'
          '网络帖子 ${summary['postsAdded'] ?? 0} 条';
    });
  }

  /// WebDAV 流程：保存配置 → 执行备份（或列出云端备份选择恢复）。
  Future<void> _webdavFlow({required bool restore}) async {
    final scope = AppScope.of(context);
    final prefs = scope.prefs;
    final serverCtrl = TextEditingController(
      text: prefs.getString('webdav_server') ?? '',
    );
    final userCtrl = TextEditingController(
      text: prefs.getString('webdav_user') ?? '',
    );
    final passCtrl = TextEditingController(
      text: SecureStore.get('webdav_pass'),
    );
    final dirCtrl = TextEditingController(
      text: prefs.getString('webdav_dir') ?? '',
    );
    final confirmed = await p.showFloatingDialog<bool>(
      context: context,
      child: p.AlertDialog(
        title: restore ? 'WebDAV 恢复' : 'WebDAV 备份',
        hasFields: true,
        actions: [
          p.TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('取消'),
          ),
          p.FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(restore ? '列出云端备份' : '开始备份'),
          ),
        ],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            p.TextField(
              controller: serverCtrl,
              keyboardType: TextInputType.url,
              decoration: const p.InputDecoration(hintText: '服务器地址 https://…'),
            ),
            p.TextField(
              controller: userCtrl,
              decoration: const p.InputDecoration(hintText: '用户名'),
            ),
            p.TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const p.InputDecoration(hintText: '密码'),
            ),
            p.TextField(
              controller: dirCtrl,
              decoration: const p.InputDecoration(hintText: '目录（可选，如 saoshu）'),
            ),
          ],
        ),
      ),
    );
    final server = serverCtrl.text.trim();
    final user = userCtrl.text.trim();
    final pass = passCtrl.text;
    final dir = dirCtrl.text.trim().replaceAll(RegExp(r'^/|/$'), '');
    serverCtrl.dispose();
    userCtrl.dispose();
    passCtrl.dispose();
    dirCtrl.dispose();
    if (confirmed != true || !mounted) return;
    // 校验先于落盘：空地址若先写 prefs 会把原本可用的配置清掉。
    if (server.isEmpty) {
      _toast('请填写服务器地址');
      return;
    }
    try {
      await prefs.setString('webdav_server', server);
      await prefs.setString('webdav_user', user);
      await SecureStore.set('webdav_pass', pass);
      await prefs.setString('webdav_dir', dir);
    } catch (error) {
      _toast('保存 WebDAV 配置失败：$error');
      return;
    }
    final client = WebDavClient(
      server: server,
      username: user,
      password: pass,
      directory: dir,
    );
    if (restore) {
      await _run(() async {
        final entries = await client.listBackups();
        if (entries.isEmpty) return '云端没有备份文件';
        if (!mounted) return '已取消';
        final picked = await p.showSheet<String>(
          context: context,
          builder: (sheetContext) => p.PrismScaffold(
            bar: PrismPageBar.of(sheetContext, title: '选择云端备份'),
            body: Builder(
              builder: (sheetContext) => ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  sheetContext.appBarInset + 12,
                  16,
                  24,
                ),
                children: [
                  for (final entry in entries)
                    p.Card(
                      onPressed: () =>
                          Navigator.of(sheetContext).pop(entry.name),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: p.ListRow(
                        leading: const p.GlyphIcon(AppGlyphs.cloud),
                        title: Text(
                          entry.name,
                          style: p.AppTextStyle.subheadline.of(sheetContext),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        if (picked == null) return '已取消';
        final db = await AppDatabase.instance.database;
        final content = await client.download(picked);
        final summary = await BackupService.restoreFromContent(
          content,
          scope.prefs,
          db,
        );
        _syncAfterRestore(scope);
        return '恢复完成：收藏 ${summary['favorites']} 条，简记 ${summary['notesAdded']} 条，'
            '网络帖子 ${summary['postsAdded'] ?? 0} 条';
      });
    } else {
      await _run(() async {
        final db = await AppDatabase.instance.database;
        final snapshot = await BackupService.buildSnapshot(scope.prefs, db);
        final stamp = DateTime.now().toIso8601String().substring(0, 19);
        final name =
            'saoshu_backup_${stamp.replaceAll(RegExp(r'[:\-]'), '')}.json';
        await client.upload(name, jsonEncode(snapshot));
        return '已上传到 WebDAV：$name';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).prefs;
    final hasWebDav = (prefs.getString('webdav_server') ?? '').isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConfigRow.open(
          glyph: AppGlyphs.download,
          title: '备份到本机',
          subtitle: '收藏 / 简记 / 设置快照，另存公共下载目录',
          onTap: _busy ? null : _localBackup,
        ),
        ConfigRow.open(
          glyph: AppGlyphs.restore,
          title: '从本机恢复',
          subtitle: '选择本地备份文件恢复',
          onTap: _busy ? null : _localRestore,
        ),
        ConfigRow.open(
          glyph: AppGlyphs.cloudUpload,
          title: '上传备份到 WebDAV',
          subtitle: hasWebDav
              ? (prefs.getString('webdav_server') ?? '')
              : '未配置服务器，点击填写',
          onTap: _busy ? null : () => _webdavFlow(restore: false),
        ),
        ConfigRow.open(
          glyph: AppGlyphs.cloudDownload,
          title: '从 WebDAV 恢复',
          subtitle: '列出云端备份并选择恢复',
          onTap: _busy ? null : () => _webdavFlow(restore: true),
        ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: p.LinearProgressIndicator(minHeight: 2),
          ),
        if (_status.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              _status,
              style: p.AppTextStyle.caption2
                  .of(context)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ),
        if (!hasWebDav)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              '提示：WebDAV 需要服务器地址、账号与密码；目录不存在会自动创建。',
              style: p.AppTextStyle.caption2
                  .of(context)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}

/// 检查更新：FlClash 式分组行（检查/下载/镜像/预览频道）。
class _UpdateRows extends StatefulWidget {
  const _UpdateRows();

  @override
  State<_UpdateRows> createState() => _UpdateRowsState();
}

class _UpdateRowsState extends State<_UpdateRows> {
  bool _checking = false;
  String _status = '';
  String _currentVersion = '';
  UpdateInfo? _latest;

  /// 预览版更新频道（prefs update_prerelease）：开启后检查包含 prerelease。
  bool _prerelease = false;
  bool _channelLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // initState 里不能碰 InheritedWidget（AppScope.of 会 assert）
    if (!_channelLoaded) {
      _channelLoaded = true;
      _prerelease =
          AppScope.of(context).prefs.getBool('update_prerelease') ?? false;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await SystemBridge.appVersion();
    if (mounted) {
      setState(() => _currentVersion = info?['version'] as String? ?? '');
    }
  }

  Future<void> _check() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _status = '';
      _latest = null;
    });
    try {
      final latest = await UpdateService.checkLatest(
        includePrerelease: _prerelease,
      );
      final current = _currentVersion;
      final isNewer = current.isEmpty
          ? false
          : UpdateService.compareVersions(latest.tag, current) > 0;
      if (mounted) {
        setState(() {
          _checking = false;
          _latest = latest;
          _status = isNewer
              ? '发现新版本 ${latest.tag}'
                    '${latest.prerelease ? '（预览版）' : ''}'
              : '已是最新版本（${latest.tag}）';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _checking = false;
          _status = '检查失败：$error';
        });
      }
    }
  }

  Future<void> _chooseMirror() async {
    final prefs = AppScope.of(context).prefs;
    final current = prefs.getString('download_mirror') ?? 'direct';
    final selected = await p.showFloatingDialog<String>(
      context: context,
      child: p.AlertDialog(
        title: '下载镜像源',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mirror in downloadMirrors)
              p.Card(
                onPressed: () => Navigator.of(context).pop(mirror.id),
                child: p.ListRow(
                  title: Text(mirror.label),
                  subtitle: mirror.prefix.isEmpty
                      ? null
                      : Text(
                          mirror.prefix,
                          style: p.AppTextStyle.caption2.of(context),
                        ),
                  trailing: current == mirror.id
                      ? const p.GlyphIcon(p.Glyphs.check)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      await prefs.setString('download_mirror', selected);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final mirror = mirrorById(
      scope.prefs.getString('download_mirror') ?? 'direct',
    );
    final hasNew = _latest != null && _status.startsWith('发现新版本');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConfigRow(
          glyph: AppGlyphs.systemUpdate,
          title: const Text('检查更新'),
          subtitle: _status.isEmpty
              ? Text('当前版本 ${_currentVersion.isEmpty ? '…' : _currentVersion}')
              : Text(_status),
          trailing: _checking
              ? const p.ActivityIndicator(size: 18)
              : const p.GlyphIcon(p.Glyphs.chevronForward, size: 18),
          onTap: _checking ? null : _check,
        ),
        if (hasNew)
          ConfigRow.open(
            glyph: AppGlyphs.download,
            title: '下载新版本 APK',
            subtitle: _latest!.tag,
            onTap: _latest!.apkUrl.isEmpty
                ? null
                : () {
                    final url = UpdateService.applyMirror(
                      _latest!.apkUrl,
                      mirror.prefix,
                    );
                    SystemBridge.openUrl(url);
                  },
          ),
        ConfigRow.open(
          glyph: AppGlyphs.globe,
          title: '下载镜像源',
          subtitle: mirror.label,
          onTap: _chooseMirror,
        ),
        ConfigRow.toggle(
          glyph: AppGlyphs.sun,
          title: '接收预览版更新',
          subtitle: '开启后检查更新会包含预发布版本',
          value: _prerelease,
          onChanged: (value) async {
            setState(() => _prerelease = value);
            final prefs = AppScope.of(context).prefs;
            await prefs.setBool('update_prerelease', value);
          },
        ),
      ],
    );
  }
}

/// 备份区块内的小按钮。
class _MiniAction extends StatelessWidget {
  final p.Glyph icon;
  final String label;
  final VoidCallback? onTap;
  const _MiniAction({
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
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          p.GlyphIcon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: p.AppTextStyle.footnote
                .of(context, emphasized: true)
                .copyWith(color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}

/// 桌面图标选择区块：四款预置图标（activity-alias 切换）。
class _IconRows extends StatefulWidget {
  const _IconRows();

  @override
  State<_IconRows> createState() => _IconRowsState();
}

class _IconChoice {
  final String id;
  final String alias;
  final String asset;
  final String label;
  const _IconChoice(this.id, this.alias, this.asset, this.label);
}

const _iconChoices = <_IconChoice>[
  _IconChoice(
    'default',
    'LauncherDefault',
    'assets/icons/preview_default.png',
    '经典',
  ),
  _IconChoice('photo', 'LauncherPhoto', 'assets/icons/preview_photo.png', '绿书'),
  _IconChoice('book', 'LauncherBook', 'assets/icons/preview_book.png', '蓝脊'),
  _IconChoice(
    'reading',
    'LauncherReading',
    'assets/icons/preview_reading.png',
    '灰页',
  ),
];

class _IconRowsState extends State<_IconRows> {
  String _selected = 'default';
  bool _applying = false;
  bool _busy = false;
  String _importStatus = '';

  void _toast(String text) => p.BannerHost.maybeOf(context)?.show(text);

  /// 从本地选图：Android 无运行时替换应用图标的 API，采用官方近似——
  /// 选图后请求用户确认，把带自定义图标的快捷方式钉到桌面（与
  /// 应用图标并存，指向主页）。
  Future<void> _importFromLocal() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _importStatus = '';
    });
    String? result;
    try {
      result = await SystemBridge.pinCustomShortcut();
    } catch (error) {
      result = error.toString();
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _importStatus = result == null
            ? '已取消'
            : result == 'pinned'
            ? '已创建桌面快捷方式（用所选图片作为图标）'
            : '导入失败：$result';
      });
    }
    _toast(
      result == null
          ? '已取消'
          : result == 'pinned'
          ? '桌面快捷方式已创建'
          : '导入失败：$result',
    );
  }

  @override
  void initState() {
    super.initState();
    _selected =
        AppScope.of(context).prefs.getString('launcher_icon') ?? 'default';
  }

  Future<void> _apply(_IconChoice choice) async {
    if (_applying || choice.id == _selected) return;
    final previous = _selected;
    setState(() {
      _applying = true;
      _selected = choice.id;
    });
    try {
      await AppScope.of(context).prefs.setString('launcher_icon', choice.id);
      await SystemBridge.setLauncherIcon(choice.alias);
      _toast('桌面图标已切换，启动器将在几秒内刷新');
    } catch (error) {
      // 原生通道失败：回滚选中态并明确报错，绝不能让 _applying
      // 卡死（页面常驻 IndexedStack，State 不会重建）。
      if (mounted) {
        setState(() => _selected = previous);
        _toast('图标切换失败：$error');
      }
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return p.ItemPositionProvider(
      position: p.ItemPosition.startAndEnd,
      child: p.Card(
        shape: p.AppShape.of(const BorderRadius.all(Radius.circular(26))),
        padding: const EdgeInsets.all(14),
        inert: true,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < _iconChoices.length; i++)
                Expanded(
                  child: p.PressSurface(
                    fill: _selected == _iconChoices[i].id
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHigh,
                    shape: p.AppShape.all(20),
                    side: BorderSide(
                      width: 2,
                      color: _selected == _iconChoices[i].id
                          ? scheme.primary
                          : p.Colors.transparent,
                    ),
                    onPressed: _applying ? null : () => _apply(_iconChoices[i]),
                    padding: const EdgeInsets.all(3),
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                _iconChoices[i].asset,
                                width: 64,
                                height: 64,
                              ),
                            ),
                            if (_selected == _iconChoices[i].id)
                              Positioned(
                                right: 0,
                                top: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: p.GlyphIcon(
                                    p.Glyphs.check,
                                    size: 12,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _iconChoices[i].label,
                          style: p.AppTextStyle.caption2
                              .of(
                                context,
                                emphasized: _selected == _iconChoices[i].id,
                              )
                              .copyWith(
                                color: _selected == _iconChoices[i].id
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MiniAction(
                  icon: AppGlyphs.imageAdd,
                  label: '从本地导入',
                  onTap: _busy ? null : _importFromLocal,
                ),
              ),
            ],
          ),
          if (_importStatus.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _importStatus,
              style: p.AppTextStyle.caption2
                  .of(context)
                  .copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: 8),
            const p.LinearProgressIndicator(minHeight: 2),
          ],
          const SizedBox(height: 10),
          Text(
            '切换后桌面图标会在几秒内刷新；部分启动器可能需要重新进入桌面。'
            '「从本地导入」会以所选图片创建桌面快捷方式（与原图标并存）。',
            style: p.AppTextStyle.caption2
                .of(context)
                .copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
        ),
      ),
    );
  }
}

/// FlClash 同款「外观」卡片：主题色板圆点（点选）+ 色彩风格/液态玻璃/导航栏样式
/// 三行选项 + 震动开关。全部实时生效并持久化。
class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ConfigSection(
      label: '外观',
      glyph: AppGlyphs.palette,
      rows: [
        _ThemeSwatches(
          selected: scope.themeId,
          onSelect: (id) {
            scope.changeTheme(id);
            if (scope.colorStyle == null) {
              // 跟随主题默认色彩风格时，切主题后重建主题即生效。
              scope.changeColorStyle(null);
            }
          },
        ),
        _OptionRow<p.ColorStyle?>(
          glyph: AppGlyphs.star,
          title: '色彩风格',
          value: scope.colorStyle,
          options: const [null, ...appColorStyles],
          labelOf: (style) => style == null ? '跟随主题' : colorStyleLabel(style),
          onChanged: scope.changeColorStyle,
        ),
        _OptionRow<p.LiquidGlassQuality?>(
          glyph: AppGlyphs.liquidGlass,
          title: '液态玻璃',
          value: scope.glassMode,
          options: [for (final mode in appGlassModes) mode.quality],
          labelOf: (quality) => appGlassModes
              .firstWhere((mode) => mode.quality == quality)
              .label,
          onChanged: scope.changeGlassMode,
        ),
        ValueListenableBuilder<bool>(
          valueListenable: scope.haptic,
          builder: (context, hapticEnabled, _) => ConfigRow.toggle(
            glyph: AppGlyphs.thumbUp,
            title: '点击震动',
            subtitle: '默认关闭；开启后仅提供轻微触感',
            value: hapticEnabled,
            onChanged: scope.setHaptic,
          ),
        ),
      ],
    );
  }
}

/// 主题色板：一行圆点（44 格），选中描环 + 勾，点击即切换。
class _ThemeSwatches extends StatelessWidget {
  const _ThemeSwatches({required this.selected, required this.onSelect});

  static const double _size = 44;
  static const double _dot = 32;
  static const double _ring = 2.5;

  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final level = context.raisedSurfaceLevel;
    return p.ItemPositionProvider(
      position: p.ItemPosition.startAndEnd,
      child: p.Card(
        shape: p.AppShape.of(const BorderRadius.all(Radius.circular(26))),
        padding: const EdgeInsets.all(10),
        inert: true,
        child: p.SurfaceScope(
          level: level,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final option in appThemes)
                _swatch(context, scheme, option),
            ],
          ),
        ),
      ),
    );
  }

  Widget _swatch(BuildContext context, p.ColorScheme scheme, AppThemeOption option) {
    final fill = Color(option.seed);
    final isSelected = option.id == selected;
    return p.PressSurface(
      fill: p.Colors.transparent,
      shape: p.AppShape.circle,
      selected: isSelected,
      childFills: true,
      onPressed: () => onSelect(option.id),
      child: Semantics(
        label: option.label,
        child: SizedBox.square(
          dimension: _size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isSelected)
                DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: p.AppShape.circle.copyWith(
                      side: BorderSide(color: fill, width: _ring),
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
              SizedBox.square(
                dimension: _dot,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: fill,
                    shape: p.AppShape.circle,
                  ),
                ),
              ),
              if (isSelected)
                p.GlyphIcon(
                  p.Glyphs.check,
                  size: 18,
                  color: p.Theme.brightnessOf(context) == Brightness.dark
                      ? const Color(0xFFFFFFFF)
                      : const Color(0xFF000000),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// FlClash `ListItem.options` 等价：一行点击 → 弹层单选 → 立即生效。
class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({
    required this.glyph,
    required this.title,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
  });

  final p.Glyph glyph;
  final String title;
  final T value;
  final List<T> options;
  final String Function(T value) labelOf;
  final ValueChanged<T> onChanged;

  Future<void> _pick(BuildContext context) async {
    // 用索引做返回值：取消 = null，选中「跟随主题/关闭」（值本身为 null）
    // 也能与取消区分开。
    final pickedIndex = await p.showFloatingDialog<int>(
      context: context,
      child: p.AlertDialog(
        title: title,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < options.length; i++)
              p.ItemPositionProvider(
                position: p.ItemPosition.get(i, options.length),
                child: p.DecorationListItem(
                  onPressed: () => Navigator.of(context).pop(i),
                  title: Text(labelOf(options[i])),
                  trailing: options[i] == value
                      ? const p.GlyphIcon(p.Glyphs.check)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
    if (pickedIndex == null) return;
    final picked = options[pickedIndex];
    if (picked == value) return;
    onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return ConfigRow(
      glyph: glyph,
      title: Text(title),
      subtitle: Text(labelOf(value)),
      trailing: const p.GlyphIcon(p.Glyphs.chevronForward, size: 18),
      onTap: () => _pick(context),
    );
  }
}
