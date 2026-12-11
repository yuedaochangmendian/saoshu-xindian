import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart' as p;

import '../app.dart';
import '../widgets/prism_app_bar.dart';
import 'browse_page.dart';
import 'glossary_page.dart';

/// 书库：分类浏览 / 名词解释 两个并列视图。
///
/// 切换逻辑：prism `SegmentedControl` + AnimatedSwitcher 内容淡入，
/// 状态全部保活（切回时子页 State 不销毁）；页签与 dock 只在滑动时隐藏，
/// 切换页签立即回显。
class BooksPage extends StatefulWidget {
  const BooksPage({super.key});

  @override
  State<BooksPage> createState() => _BooksPageState();
}

class _BooksPageState extends State<BooksPage> {
  int _index = 0;

  static const _segments = <(int, String)>[(0, '分类浏览'), (1, '名词解释')];

  AppScope? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 首页快捷入口跳进来时，先把内容切回「分类浏览」页签。
    final scope = AppScope.of(context);
    if (_scope != scope) {
      _scope?.browseJump.removeListener(_onBrowseJump);
      scope.browseJump.addListener(_onBrowseJump);
      _scope = scope;
    }
  }

  void _onBrowseJump() {
    final scope = _scope;
    if (scope == null || !mounted) return;
    final v = scope.browseJump.value;
    if (v == null) return;
    if (v == '__glossary__') {
      scope.browseJump.value = null;
      _select(1);
    } else if (_index != 0) {
      _select(0);
    }
  }

  @override
  void dispose() {
    _scope?.browseJump.removeListener(_onBrowseJump);
    super.dispose();
  }

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    // 切换页签时复位隐藏状态：页签只随滑动隐藏，切页必回显。
    AppScope.of(context).dockHidden.value = false;
  }

  @override
  Widget build(BuildContext context) {
    return p.PrismScaffold(
      bar: PrismPageBar.of(context, title: '书库'),
      body: Builder(builder: (context) {
        // shell 已提供 BottomInsetScope；这里只取一次 dock 高度，不再叠加系统底边。
        final dockInset = p.NavigationDock.insetOf(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding:
                  EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, 8),
              child: ValueListenableBuilder<bool>(
                valueListenable: AppScope.of(context).dockHidden,
                builder: (context, hidden, child) => AnimatedSlide(
                  offset: hidden ? const Offset(0, -1.6) : Offset.zero,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: hidden
                        ? const SizedBox(width: double.infinity, height: 0)
                        : child!,
                  ),
                ),
                child: p.SegmentedControl<int>(
                  segments: _segments,
                  value: _index,
                  onChanged: _select,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, dockInset),
                child: NotificationListener<ScrollUpdateNotification>(
                  onNotification: (notification) {
                    // 下滑隐藏 dock 与二级页签，上滑立即出现。
                    // 横向滚动（分类芯片、日期筛选）不触发隐藏。
                    if (notification.metrics.axis != Axis.vertical) {
                      return false;
                    }
                    final hidden = AppScope.of(context).dockHidden;
                    if (notification.scrollDelta == null) return false;
                    final delta = notification.scrollDelta!;
                    if (delta > 6 &&
                        notification.metrics.pixels > 60 &&
                        !hidden.value) {
                      hidden.value = true;
                    } else if (delta < -6 && hidden.value) {
                      hidden.value = false;
                    }
                    return false;
                  },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                                begin: const Offset(0, 0.02), end: Offset.zero)
                            .animate(animation),
                        child: child,
                      ),
                    ),
                    child: _pageFor(_index),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _pageFor(int index) {
    switch (index) {
      case 0:
        return BrowseSection(key: ValueKey('page-$index'));
      default:
        return GlossarySection(key: ValueKey('page-\$index'));
    }
  }
}
