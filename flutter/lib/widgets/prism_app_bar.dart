import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

/// 主页面组共用的顶栏工厂：全应用唯一的 `p.ScaffoldBar` + `p.AppBar` 构造点。
///
/// `p.AppBar` 不是 PreferredSizeWidget，`p.PrismScaffold.bar` 却要求一个；
/// 所以这里实现 PreferredSizeWidget，把 `p.ScaffoldBar` 作为唯一实现包裹起来，
/// 避免每个页面各自传参漂移（方案 §4 共享组件边界）。
class PrismPageBar extends StatelessWidget implements PreferredSizeWidget {
  const PrismPageBar({
    super.key,
    this.title,
    this.titleWidget,
    this.actions = const [],
    this.leading,
    this.centerTitle = false,
    this.isCompact = false,
    this.loading,
    this.titleSpacing,
  }) : assert(title != null || titleWidget != null);

  /// 页面级快捷构造：从上下文推导紧凑布局（ViewScope 由 PrismApp.builder 提供）。
  static PrismPageBar of(
    BuildContext context, {
    String? title,
    Widget? titleWidget,
    List<Widget> actions = const [],
    Widget? leading,
    bool centerTitle = false,
    ValueListenable<bool>? loading,
    double? titleSpacing,
  }) {
    return PrismPageBar(
      title: title,
      titleWidget: titleWidget,
      actions: actions,
      leading: leading,
      centerTitle: centerTitle,
      isCompact: p.isCompactBar(context, p.ViewScope.isMobileOf(context)),
      loading: loading,
      titleSpacing: titleSpacing,
    );
  }

  ///  pushes 页面的返回按钮（prism 组件，不依赖 Material BackButton）。
  static Widget backButton(BuildContext context, {String tooltip = '返回'}) {
    return p.IconButton(
      tooltip: tooltip,
      onPressed: () => Navigator.of(context).maybePop(),
      icon: const p.GlyphIcon(p.Glyphs.chevronBack),
    );
  }

  static final ValueNotifier<bool> _idleLoading = ValueNotifier<bool>(false);

  final String? title;
  final Widget? titleWidget;
  final List<Widget> actions;
  final Widget? leading;
  final bool centerTitle;
  final bool isCompact;
  final ValueListenable<bool>? loading;
  final double? titleSpacing;

  @override
  Size get preferredSize =>
      Size.fromHeight(isCompact ? p.sheetToolbarHeight : p.pageToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return p.ScaffoldBar(
      isCompact: isCompact,
      listenable: Listenable.merge(const []),
      loading: loading ?? _idleLoading,
      builder: (context) => p.AppBar(
        leading: leading,
        title: titleWidget ?? Text(title!),
        // FlClash 同款分组胶囊，但不使用上游 TonalButtonGroup 的 ElasticPress：
        // 拖动按钮时弹性位移会被顶栏 ClipRect 截断、并被淡出遮罩盖住下半截。
        actions: actions.length > 1
            ? [_BarActionGroup(actions: actions)]
            : actions,
        centerTitle: centerTitle,
        titleSpacing: titleSpacing,
      ),
    );
  }
}

/// 顶栏多按钮组：共享一枚胶囊底，按钮之间不留缝；无弹性按压位移，
/// 拖动时按钮本体不动（避免被顶栏裁剪出"半截遮罩"）。
class _BarActionGroup extends StatelessWidget {
  const _BarActionGroup({required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: context.raisedSurfaceLevel.colorOf(scheme),
        shape: p.AppShape.full,
      ),
      child: p.TonalButtonTheme(
        grouped: true,
        size: p.TonalButtonSize.bar,
        child: Row(mainAxisSize: MainAxisSize.min, children: actions),
      ),
    );
  }
}

/// 在 `p.PrismScaffold` 的 body 内调用，取实际浮动顶栏高度。
/// 底部通过 shell 注入的 `BottomInsetScope` 计入 dock，系统栏只加一次。
EdgeInsets pageListPadding(
  BuildContext context, {
  bool dockInset = false,
  bool belowBar = false,
  double horizontal = 16,
  double top = 12,
  double bottom = 16,
}) {
  return EdgeInsets.fromLTRB(
    horizontal,
    (belowBar ? 0 : context.appBarInset) + top,
    horizontal,
    (dockInset ? context.bottomInset : MediaQuery.paddingOf(context).bottom) +
        bottom,
  );
}
