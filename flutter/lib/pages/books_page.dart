import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart' as p;

import '../app.dart';
import '../widgets/prism_app_bar.dart';
import 'browse_page.dart';
import 'glossary_page.dart';

/// 书库：分类浏览 / 名词解释 两个并列视图。
///
/// 页签与 dock 随纵向滑动隐藏，切换页签立即回显。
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
      headerBuilder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: ValueListenableBuilder<bool>(
          valueListenable: AppScope.of(context).dockHidden,
          builder: (context, hidden, child) => context.disableAnimations
              ? (hidden ? const SizedBox.shrink() : child!)
              : p.AnimatedVisibility.bottomNavigation(
                  visible: !hidden,
                  child: child!,
                ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: p.SegmentedControl<int>(
              segments: _segments,
              value: _index,
              onChanged: _select,
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (notification) {
            // 横向滚动分类不改变 dock 与页签的可见状态。
            if (notification.metrics.axis != Axis.vertical) return false;
            final delta = notification.scrollDelta;
            if (delta == null) return false;
            final hidden = AppScope.of(context).dockHidden;
            if (delta > 6 &&
                notification.metrics.pixels > 60 &&
                !hidden.value) {
              hidden.value = true;
            } else if (delta < -6 && hidden.value) {
              hidden.value = false;
            }
            return false;
          },
          child: p.FadeBox(
            alignment: Alignment.topCenter,
            child: _pageFor(_index),
          ),
        ),
      ),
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
