import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart' as p;

/// Prism 风格下拉刷新容器。
///
/// prism_ui 没有现成的下拉刷新组件（见迁移方案 §2.3 / 风险 R9）。这里用
/// [NotificationListener] 监听子滚动视图的 overscroll：Android 的
/// ClampingScrollPhysics 越界时发 [OverscrollNotification]，iOS 的
/// BouncingScrollPhysics 则把 pixels 拉到 minScrollExtent 之下并发
/// [ScrollUpdateNotification]；两条路径都折算成同一份下拉距离，超过
/// 阈值后于 [ScrollEndNotification] 触发 [onRefresh]，异步完成后收起
/// 指示器。行为与 Material `RefreshIndicator` 的 onRefresh 语义一致：
/// 刷新期间忽略新的下拉，指示器持续到 Future 完成。
class PrismRefresh extends StatefulWidget {
  const PrismRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.threshold = 64,
    this.indicatorColor,
  });

  /// 刷新回调；返回的 Future 完成前视为刷新中。
  final Future<void> Function() onRefresh;

  final Widget child;

  /// 触发刷新所需的下拉距离（逻辑像素）。
  final double threshold;

  final Color? indicatorColor;

  @override
  State<PrismRefresh> createState() => _PrismRefreshState();
}

class _PrismRefreshState extends State<PrismRefresh> {
  double _pull = 0;
  bool _dragging = false;
  bool _refreshing = false;

  static const _maxPullFactor = 1.6;

  double get _maxPull => widget.threshold * _maxPullFactor;

  bool get _showIndicator => _refreshing || _pull > 0;

  Future<void> _run() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _pull = widget.threshold;
    });
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
          _pull = 0;
        });
      }
    }
  }

  void _resetPull() {
    if (_pull == 0) return;
    setState(() => _pull = 0);
  }

  bool _onNotification(ScrollNotification notification) {
    // 只处理最外层滚动视图；楼中楼/嵌套列表不触发全局刷新。
    if (notification.depth != 0 || !mounted) return false;
    if (_refreshing) return false;

    if (notification is ScrollStartNotification) {
      _dragging = notification.dragDetails != null;
      return false;
    }

    if (notification is OverscrollNotification && _dragging) {
      if (notification.metrics.extentBefore <= 0 &&
          notification.overscroll < 0) {
        // Android Clamping：overscroll 为负值，取反累加。
        setState(() {
          _pull = (_pull - notification.overscroll).clamp(0.0, _maxPull);
        });
      } else if (_pull != 0) {
        // 回到正常滚动区域（或底部越界）：撤销本次下拉。
        setState(() => _pull = 0);
      }
      return false;
    }

    if (notification is ScrollUpdateNotification && _dragging) {
      final metrics = notification.metrics;
      if (metrics.extentBefore <= 0) {
        // iOS Bouncing：pixels 被拉到顶部之下。
        final over = metrics.minScrollExtent - metrics.pixels;
        final next = over > 0 ? over.clamp(0.0, _maxPull) : 0.0;
        if (next != _pull) setState(() => _pull = next);
      } else if (_pull != 0) {
        setState(() => _pull = 0);
      }
      return false;
    }

    if (notification is ScrollEndNotification) {
      _dragging = false;
      final shouldRefresh = _pull >= widget.threshold;
      if (shouldRefresh) {
        _run();
      } else {
        _resetPull();
      }
      return false;
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.indicatorColor ?? context.colorScheme.onSurfaceVariant;
    final progress = widget.threshold <= 0
        ? 1.0
        : (_pull / widget.threshold).clamp(0.0, 1.0);
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onNotification,
          child: widget.child,
        ),
        if (_showIndicator)
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Opacity(
                  opacity: _refreshing ? 1 : progress,
                  child: p.ActivityIndicator(
                    size: 22,
                    color: color,
                    semanticLabel: _refreshing ? '正在刷新' : null,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
