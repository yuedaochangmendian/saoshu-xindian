import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'pages/books_page.dart';
import 'pages/collection_page.dart';
import 'pages/home_page.dart';
import 'pages/tieba/forum_page.dart';
import 'pages/settings_page.dart';
import 'prefs.dart';
import 'widgets/prism_dock.dart';
import 'widgets/prism_navigation_dock.dart';

/// 全局共享状态。
class AppScope extends InheritedWidget {
  final SharedPreferences prefs;
  final Favorites favorites;
  final String themeId;
  final ValueChanged<String> changeTheme;

  /// 色彩风格覆盖（null = 按主题默认 vivid/tinted）。
  final p.ColorStyle? colorStyle;
  final ValueChanged<p.ColorStyle?> changeColorStyle;

  /// 液态玻璃档位（null = 关闭）。
  final p.LiquidGlassQuality? glassMode;
  final ValueChanged<p.LiquidGlassQuality?> changeGlassMode;

  /// dock 滚动隐藏开关（书库页下滑隐藏、上滑出现，切页自动复位）。
  final ValueNotifier<bool> dockHidden;

  /// 点击震动开关的实时状态（设置页与 dock 共享）。
  final ValueNotifier<bool> haptic;
  final ValueChanged<bool> setHaptic;

  /// 当前 dock 页索引（提升到全局：首页快捷入口可直达书库/网络等页）。
  final ValueNotifier<int> tabIndex;

  /// 首页 → 分类浏览的跳转信号（值为目标分类名，消费后置 null）。
  final ValueNotifier<String?> browseJump;

  const AppScope({
    super.key,
    required this.prefs,
    required this.favorites,
    required this.themeId,
    required this.changeTheme,
    required this.colorStyle,
    required this.changeColorStyle,
    required this.glassMode,
    required this.changeGlassMode,
    required this.dockHidden,
    required this.haptic,
    required this.setHaptic,
    required this.tabIndex,
    required this.browseJump,
    required super.child,
  });

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) =>
      themeId != old.themeId ||
      colorStyle != old.colorStyle ||
      glassMode != old.glassMode;
}

/// 主外壳：五个页面 + 官方 Prism 浮动 dock。
/// 页面：首页 / 书库（分类浏览+名词解释）/ 网络浏览 / 收藏与简记 / 配置。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _labels = ['首页', '书库', '网络', '收藏', '配置'];

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    const pages = [
      HomePage(),
      BooksPage(),
      TiebaForumPage(),
      CollectionPage(),
      SettingsPage(),
    ];
    // 页面铺满全屏，dock 以 Positioned 直接叠在内容上（不用 PrismScaffold.foot，
    // 因为 IndexedStack 保活 5 个页面、dock 必须只有一份）。
    return p.Surface(
      color: p.SurfaceLevel.page.colorOf(p.Theme.of(context).colorScheme),
      child: Stack(
        children: [
          Positioned.fill(
            child: MediaQuery.removePadding(
              removeLeft: true,
              removeRight: true,
              context: context,
              child: p.BottomInsetScope(
                // 让 tab 页可用 `context.bottomInset` 一次算清「系统栏 + 浮动
                // dock」占位；context.bottomInset 会再加系统栏 padding，故这里
                // 减去它，避免双重留白（方案 R11）。
                inset:
                    (NavigationDock.insetOf(context) -
                            MediaQuery.paddingOf(context).bottom)
                        .clamp(0.0, double.infinity),
                child: ValueListenableBuilder<int>(
                  valueListenable: scope.tabIndex,
                  builder: (context, index, _) =>
                      IndexedStack(index: index, children: pages),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: scope.dockHidden,
              builder: (context, hidden, child) => AnimatedSlide(
                offset: hidden ? const Offset(0, 1.6) : Offset.zero,
                duration: context.motionDuration(
                  const Duration(milliseconds: 220),
                ),
                curve: Curves.easeOutCubic,
                child: ExcludeSemantics(
                  excluding: hidden,
                  child: ExcludeFocus(
                    excluding: hidden,
                    child: IgnorePointer(ignoring: hidden, child: child),
                  ),
                ),
              ),
              child: ValueListenableBuilder<int>(
                valueListenable: scope.tabIndex,
                builder: (context, index, child) => PrismDock(
                  index: index,
                  labels: _labels,
                  onTap: (i) {
                    if (i != index) {
                      scope.dockHidden.value = false;
                      scope.tabIndex.value = i;
                    }
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
