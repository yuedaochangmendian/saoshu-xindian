import 'dart:ui' show Brightness, Color;

import 'package:flutter/widgets.dart' show BuildContext;
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart' as p;

import 'app_glyphs.dart';

/// 分类「贴纸」样式的唯一来源：每种帖子类型一个配色对 + 图标，
/// 卡片徽章与详情页头卡染色都从这里取，保证全应用色调统一。
class CategoryStyle {
  final Color container;
  final Color onContainer;
  final Glyph icon;
  const CategoryStyle(this.container, this.onContainer, this.icon);
}

const _fallback = CategoryStyle(
  Color(0xFFECEFF1),
  Color(0xFF37474F),
  AppGlyphs.bookmark,
);

const categoryStyles = <String, CategoryStyle>{
  '扫书': CategoryStyle(
    Color(0xFFFFECB3),
    Color(0xFF7A5C00),
    AppGlyphs.bookOpen,
  ),
  '推书': CategoryStyle(
    Color(0xFFC8E6C9),
    Color(0xFF1C5E20),
    AppGlyphs.thumbUp,
  ),
  '排雷': CategoryStyle(
    Color(0xFFFFCDD2),
    Color(0xFF8C1D18),
    AppGlyphs.warning,
  ),
  '书评': CategoryStyle(
    Color(0xFFC5CAE9),
    Color(0xFF1A2B8C),
    AppGlyphs.review,
  ),
  '讨论': CategoryStyle(
    Color(0xFFE1BEE7),
    Color(0xFF541B6D),
    AppGlyphs.forum,
  ),
  '求书': CategoryStyle(Color(0xFFFFE0B2), Color(0xFF8A5000), AppGlyphs.question),
  '卷首': CategoryStyle(
    Color(0xFFD7E3E8),
    Color(0xFF26343B),
    AppGlyphs.bookmark,
  ),
};

CategoryStyle categoryStyleOf(String category) =>
    categoryStyles[category] ?? _fallback;

/// 详情头卡在两种亮度下的配色：浅色模式 = 浅染底 + 深字；
/// 夜间模式 = 极浅染底 + 提亮字（避免浅色贴纸色在暗底上发灰、深字不可读）。
class CategoryHeaderColors {
  final Color background;
  final Color text;
  final Color subText;
  const CategoryHeaderColors({
    required this.background,
    required this.text,
    required this.subText,
  });
}

CategoryHeaderColors categoryHeaderOf(BuildContext context, String category) {
  final style = categoryStyleOf(category);
  final dark = p.Theme.brightnessOf(context) == Brightness.dark;
  if (dark) {
    return CategoryHeaderColors(
      background: style.container.withValues(alpha: 0.16),
      text: Color.lerp(style.container, const Color(0xFFFFFFFF), 0.80)!,
      subText: Color.lerp(style.container, const Color(0xFFFFFFFF), 0.60)!,
    );
  }
  return CategoryHeaderColors(
    background: style.container.withValues(alpha: 0.42),
    text: style.onContainer,
    subText: style.onContainer.withValues(alpha: 0.85),
  );
}
