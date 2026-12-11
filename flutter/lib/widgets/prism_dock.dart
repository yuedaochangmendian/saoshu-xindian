import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

/// 全局导航 dock 的 Prism 实现（W3）。
///
/// 用官方 `p.NavigationDock` 替换旧的 Bettbox 自绘胶囊 dock（旧 `AppDock`
/// 作为 L2 回退保险保留到 W7，现已在 W7 清理删除）。
///
/// 已知变化（方案 §3.4 / O2）：`p.NavigationDock` 内部无条件
/// `HapticFeedback.selectionClick()`，设置页「点击震动」开关无法关闭该反馈；
/// 一期接受并在发布说明登记。
///
/// `NavigationDockDestination` 只接受 `Glyph`（内置 `Glyphs` 无 home/grid/
/// globe/star/storage），故在此定义 5 个 24dp 笔画图标。
class PrismDock extends StatelessWidget {
  const PrismDock({
    super.key,
    required this.index,
    required this.onTap,
    this.labels = defaultLabels,
  });

  static const defaultLabels = <String>['首页', '书库', '网络', '收藏', '配置'];

  final int index;
  final List<String> labels;
  final ValueChanged<int> onTap;

  static const _glyphs = <p.Glyph>[
    _Glyphs.home,
    _Glyphs.library,
    _Glyphs.network,
    _Glyphs.favorite,
    _Glyphs.data,
  ];

  @override
  Widget build(BuildContext context) {
    assert(labels.length == _glyphs.length, 'dock 标签数量必须为 5');
    return p.NavigationDock(
      selectedIndex: index,
      onSelected: onTap,
      destinations: [
        for (var i = 0; i < _glyphs.length; i++)
          p.NavigationDockDestination(glyph: _glyphs[i], label: labels[i]),
      ],
    );
  }
}

/// 5 个自定义 Glyph（24×24 画布，居中笔画；见 `p.Glyph`/`GlyphPolyline` 等）。
abstract final class _Glyphs {
  /// 首页：屋顶 + 墙体 + 门。
  static const home = p.Glyph([
    p.GlyphPolyline([
      p.GlyphVertex(3.5, 11),
      p.GlyphVertex(12, 4.5, 0.6),
      p.GlyphVertex(20.5, 11),
    ], role: p.GlyphRole.line),
    p.GlyphPolyline([
      p.GlyphVertex(5.5, 10.5),
      p.GlyphVertex(5.5, 19.5),
      p.GlyphVertex(18.5, 19.5),
      p.GlyphVertex(18.5, 10.5),
    ], role: p.GlyphRole.line),
    p.GlyphPolyline([
      p.GlyphVertex(10, 19.5),
      p.GlyphVertex(10, 14),
      p.GlyphVertex(14, 14),
      p.GlyphVertex(14, 19.5),
    ], role: p.GlyphRole.detail),
  ]);

  /// 书库：四宫格（分类浏览）。
  static const library = p.Glyph([
    p.GlyphBox(4, 4, 11, 11, 2.2, role: p.GlyphRole.line),
    p.GlyphBox(13, 4, 20, 11, 2.2, role: p.GlyphRole.line),
    p.GlyphBox(4, 13, 11, 20, 2.2, role: p.GlyphRole.line),
    p.GlyphBox(13, 13, 20, 20, 2.2, role: p.GlyphRole.line),
  ]);

  /// 网络：球体 + 赤道 + 经线。
  static const network = p.Glyph([
    p.GlyphCircle(12, 12, 8.2, role: p.GlyphRole.line),
    p.GlyphPolyline([
      p.GlyphVertex(3.8, 12),
      p.GlyphVertex(20.2, 12),
    ], role: p.GlyphRole.line),
    p.GlyphOval(8, 3.8, 16, 20.2, role: p.GlyphRole.line),
  ]);

  /// 收藏：五角星。
  static const favorite = p.Glyph([
    p.GlyphPolyline(
      [
        p.GlyphVertex(12, 3.6),
        p.GlyphVertex(14.3, 9.2, 0.7),
        p.GlyphVertex(20.2, 9.6, 0.7),
        p.GlyphVertex(15.7, 13.4, 0.7),
        p.GlyphVertex(17.1, 19.2, 0.7),
        p.GlyphVertex(12, 16.1, 0.7),
        p.GlyphVertex(6.9, 19.2, 0.7),
        p.GlyphVertex(8.3, 13.4, 0.7),
        p.GlyphVertex(3.8, 9.6, 0.7),
        p.GlyphVertex(9.7, 9.2, 0.7),
      ],
      closed: true,
      role: p.GlyphRole.line,
    ),
  ]);

  /// 数据：圆柱数据库。
  static const data = p.Glyph([
    p.GlyphOval(4.5, 3.5, 19.5, 9, role: p.GlyphRole.line),
    p.GlyphPolyline([
      p.GlyphVertex(4.5, 6.25),
      p.GlyphVertex(4.5, 17.75),
    ], role: p.GlyphRole.line),
    p.GlyphPolyline([
      p.GlyphVertex(19.5, 6.25),
      p.GlyphVertex(19.5, 17.75),
    ], role: p.GlyphRole.line),
    p.GlyphArc(12, 17.75, 7.5, 0, math.pi, role: p.GlyphRole.line),
  ]);
}
