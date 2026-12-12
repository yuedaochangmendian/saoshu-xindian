import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:prism_ui/prism_ui.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'l10n/prism_ui_zh.dart';
import 'prefs.dart';
import 'network/tieba_client.dart';
import 'services/secure_store.dart';
import 'services/system_bridge.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await AppPrefs().load();
  await SecureStore.init(prefs);
  await TiebaClient.ensureDevice((key) => prefs.getString(key), (
    key,
    value,
  ) async {
    if (value.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, value);
    }
  });
  // 默认桌面图标为「灰页」：从未选过图标的设备（含从旧版升级）一次性切过去。
  if (prefs.getString('launcher_icon') == null) {
    await prefs.setString('launcher_icon', 'reading');
    await SystemBridge.setLauncherIcon('LauncherReading');
  }
  runApp(SaoshuApp(prefs: prefs));
}

class SaoshuApp extends StatefulWidget {
  final SharedPreferences prefs;
  const SaoshuApp({super.key, required this.prefs});

  @override
  State<SaoshuApp> createState() => _SaoshuAppState();
}

class _SaoshuAppState extends State<SaoshuApp> {
  late String _themeId;
  late Favorites _favorites;
  p.ColorStyle? _colorStyle;
  p.LiquidGlassQuality? _glassMode;

  @override
  void initState() {
    super.initState();
    // 默认主题：深海蓝（vivid 鲜艳风格）；未知/缺失 id 一并回退。
    _themeId = widget.prefs.getString('theme_id') ?? defaultThemeId;
    if (!appThemes.any((t) => t.id == _themeId)) _themeId = defaultThemeId;
    _favorites = Favorites(widget.prefs);
    _favorites.addListener(_rebuild);
    _colorStyle = _parseColorStyle(widget.prefs.getString('color_style'));
    _glassMode = _parseGlass(widget.prefs.getString('liquid_glass'));
  }

  final ValueNotifier<bool> _dockHidden = ValueNotifier<bool>(false);

  /// 全局 dock 页索引（首页快捷入口/返回逻辑使用）。
  final ValueNotifier<int> _tabIndex = ValueNotifier<int>(0);

  /// 首页 → 书库·分类浏览 的跳转信号（分类名，消费后置 null）。
  final ValueNotifier<String?> _browseJump = ValueNotifier<String?>(null);

  /// 点击震动开关：dock 与设置页共享同一份实时状态。
  late final ValueNotifier<bool> _haptic = ValueNotifier<bool>(
    widget.prefs.getBool('haptic_enabled') ?? false,
  );

  void _setHaptic(bool enabled) {
    _haptic.value = enabled;
    widget.prefs.setBool('haptic_enabled', enabled);
  }

  @override
  void dispose() {
    _dockHidden.dispose();
    _haptic.dispose();
    _tabIndex.dispose();
    _browseJump.dispose();
    _favorites.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _changeTheme(String id) {
    setState(() => _themeId = id);
    widget.prefs.setString('theme_id', id);
  }

  static p.ColorStyle? _parseColorStyle(String? raw) {
    for (final style in appColorStyles) {
      if (style.name == raw) return style;
    }
    return null;
  }

  static p.LiquidGlassQuality? _parseGlass(String? raw) {
    switch (raw) {
      case 'standard':
        return p.LiquidGlassQuality.standard;
      case 'ultra':
        return p.LiquidGlassQuality.ultra;
      default:
        return null;
    }
  }

  void _changeColorStyle(p.ColorStyle? style) {
    setState(() => _colorStyle = style);
    if (style == null) {
      widget.prefs.remove('color_style');
    } else {
      widget.prefs.setString('color_style', style.name);
    }
  }

  void _changeGlassMode(p.LiquidGlassQuality? quality) {
    setState(() => _glassMode = quality);
    if (quality == null) {
      widget.prefs.remove('liquid_glass');
    } else {
      widget.prefs.setString('liquid_glass', quality.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      prefs: widget.prefs,
      favorites: _favorites,
      themeId: _themeId,
      changeTheme: _changeTheme,
      colorStyle: _colorStyle,
      changeColorStyle: _changeColorStyle,
      glassMode: _glassMode,
      changeGlassMode: _changeGlassMode,
      dockHidden: _dockHidden,
      haptic: _haptic,
      setHaptic: _setHaptic,
      tabIndex: _tabIndex,
      browseJump: _browseJump,
      child: p.PrismApp(
        title: '扫书新典',
        debugShowCheckedModeBanner: false,
        theme: buildPrismTheme(
          _themeId,
          Brightness.light,
          styleOverride: _colorStyle,
        ),
        darkTheme: buildPrismTheme(
          _themeId,
          Brightness.dark,
          styleOverride: _colorStyle,
        ),
        themeMode: p.ThemeMode.system,
        liquidGlass: _glassMode,
        localizationsDelegates: const [
          ZhUiLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
        builder: (context, child) {
          final size = MediaQuery.sizeOf(context);
          return p.ViewScope(
            size: size,
            isMobile: size.width < 600,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const HomeShell(),
      ),
    );
  }
}
