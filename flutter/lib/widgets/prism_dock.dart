import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;

import 'prism_navigation_dock.dart';

/// 全局导航 dock：派生版 `NavigationDock`（见 prism_navigation_dock.dart 头注，
/// 标签 12sp/w600 + 选中弹跳，对齐 FlClash 风格）+ 5 个自绘 Glyph。
///
/// 已知变化（方案 §3.4 / O2）：dock 内部无条件
/// `HapticFeedback.selectionClick()`，设置页「点击震动」开关无法关闭该反馈；
/// 一期接受并在发布说明登记。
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
    return NavigationDock(
      selectedIndex: index,
      onSelected: onTap,
      destinations: [
        for (var i = 0; i < _glyphs.length; i++)
          NavigationDockDestination(glyph: _glyphs[i], label: labels[i]),
      ],
    );
  }
}

/// 5 个自定义 Glyph（24×24 画布，居中笔画；见 `p.Glyph`/`GlyphPolyline` 等）。
abstract final class _Glyphs {
  /// 首页：FlClash dashboard 同款四宫格（不等高，右上小块）。
  static const home = p.Glyph([
    p.GlyphBox(3.5, 3.5, 10.5, 11.5, 2),
    p.GlyphBox(13.5, 3.5, 20.5, 9.5, 2),
    p.GlyphBox(3.5, 14.5, 10.5, 20.5, 2),
    p.GlyphBox(13.5, 12.5, 20.5, 20.5, 2),
  ]);

  /// 书库：翻开的书（与分类「扫书」贴纸同形，闭合路径不重复首点）。
  static const library = p.Glyph([
    p.GlyphPolyline(
      [
        p.GlyphVertex(12, 6.2),
        p.GlyphVertex(8.5, 4.6, 0.5),
        p.GlyphVertex(3.5, 5.4, 0.5),
        p.GlyphVertex(3.5, 18.2, 0.5),
        p.GlyphVertex(8.5, 17.4, 0.5),
        p.GlyphVertex(12, 19, 0.5),
        p.GlyphVertex(15.5, 17.4, 0.5),
        p.GlyphVertex(20.5, 18.2, 0.5),
        p.GlyphVertex(20.5, 5.4, 0.5),
        p.GlyphVertex(15.5, 4.6, 0.5),
      ],
      closed: true,
      role: p.GlyphRole.line,
    ),
    p.GlyphPolyline([
      p.GlyphVertex(12, 6.2),
      p.GlyphVertex(12, 19),
    ], role: p.GlyphRole.detail),
  ]);

  /// 网络：FlClash proxies 同款地球（经线/赤道为 detail，选中时镂空）。
  static const network = p.Glyph([
    p.GlyphCircle(12, 12, 8.8),
    p.GlyphOval(8.2, 3.2, 15.8, 20.8, role: p.GlyphRole.detail),
    p.GlyphPolyline([
      p.GlyphVertex(3.2, 12),
      p.GlyphVertex(20.8, 12),
    ], role: p.GlyphRole.detail),
  ]);

  /// 收藏：FlClash star 同款圆角五角星（body 填充，选中实心）。
  static const favorite = p.Glyph([
    p.GlyphPolyline([
      p.GlyphVertex(12, 3.2, 1.2),
      p.GlyphVertex(14.41, 9.48, 0.6),
      p.GlyphVertex(21.13, 9.83, 1.2),
      p.GlyphVertex(15.9, 14.07, 0.6),
      p.GlyphVertex(17.64, 20.57, 1.2),
      p.GlyphVertex(12, 16.9, 0.6),
      p.GlyphVertex(6.36, 20.57, 1.2),
      p.GlyphVertex(8.1, 14.07, 0.6),
      p.GlyphVertex(2.87, 9.83, 1.2),
      p.GlyphVertex(9.59, 9.48, 0.6),
    ], closed: true),
  ]);

  /// 配置：FlClash settings 同款齿轮（body 填充 + detail 中心孔）。
  static const data = p.Glyph([
    p.GlyphPolyline([
      p.GlyphVertex(9.87, 5.44, 0.6),
      p.GlyphVertex(10.09, 3, 0.9),
      p.GlyphVertex(13.91, 3, 0.9),
      p.GlyphVertex(14.13, 5.44, 0.6),
      p.GlyphVertex(16.62, 6.87, 0.6),
      p.GlyphVertex(18.84, 5.84, 0.9),
      p.GlyphVertex(20.75, 9.16, 0.9),
      p.GlyphVertex(18.75, 10.57, 0.6),
      p.GlyphVertex(18.75, 13.43, 0.6),
      p.GlyphVertex(20.75, 14.84, 0.9),
      p.GlyphVertex(18.84, 18.16, 0.9),
      p.GlyphVertex(16.62, 17.13, 0.6),
      p.GlyphVertex(14.13, 18.56, 0.6),
      p.GlyphVertex(13.91, 21, 0.9),
      p.GlyphVertex(10.09, 21, 0.9),
      p.GlyphVertex(9.87, 18.56, 0.6),
      p.GlyphVertex(7.38, 17.13, 0.6),
      p.GlyphVertex(5.16, 18.16, 0.9),
      p.GlyphVertex(3.25, 14.84, 0.9),
      p.GlyphVertex(5.25, 13.43, 0.6),
      p.GlyphVertex(5.25, 10.57, 0.6),
      p.GlyphVertex(3.25, 9.16, 0.9),
      p.GlyphVertex(5.16, 5.84, 0.9),
      p.GlyphVertex(7.38, 6.87, 0.6),
    ], closed: true),
    p.GlyphCircle(12, 12, 3, role: p.GlyphRole.detail),
  ]);
}
