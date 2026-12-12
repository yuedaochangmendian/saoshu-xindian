import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart' as p;

/// 默认主题：深海蓝（TiebaLite 色板，vivid 鲜艳风格）。
const defaultThemeId = 'tieba_blue';

/// 五套主题的种子色（与原生版一致的识别色）。
class AppThemeOption {
  final String id;
  final String label;
  final int seed;
  const AppThemeOption(this.id, this.label, this.seed);
}

const appThemes = <AppThemeOption>[
  AppThemeOption('teal', '松石绿', 0xFF009688),
  AppThemeOption('ocean', '海盐蓝', 0xFF1E88E5),
  AppThemeOption('amber', '琥珀棕', 0xFFA66A2E),
  AppThemeOption('rose', '樱雾粉', 0xFFC75B7A),
  AppThemeOption('violet', '暮云紫', 0xFF7E57C2),
  // TiebaLite 官方色板（深海蓝 #4477E0 / 少女粉 #FF9A9E / 新年红 #C51100
  // / 星空紫 #512DA8 / 高级黑主色）——名字与色值取自其 strings/colors 资源。
  AppThemeOption('tieba_blue', '深海蓝', 0xFF4477E0),
  AppThemeOption('tieba_pink', '少女粉', 0xFFFF9A9E),
  AppThemeOption('tieba_red', '新年红', 0xFFC51100),
  AppThemeOption('tieba_purple', '星空紫', 0xFF512DA8),
  AppThemeOption('tieba_black', '高级黑', 0xFF171717),
];

/// 取主题配置项；未知 id 回退到首个主题。
AppThemeOption themeOptionOf(String themeId) => appThemes.firstWhere(
  (t) => t.id == themeId,
  orElse: () => appThemes.firstWhere((t) => t.id == defaultThemeId),
);

/// 色彩风格按主题分组：TiebaLite 官方色板走 `vivid`（高彩度强调色、中性表面），
/// 基础五色与高级黑走 `tinted`（强调色与表面都带种子色相，整体更统一柔和）。
p.ColorStyle themeStyleOf(String themeId) {
  switch (themeId) {
    case 'tieba_blue':
    case 'tieba_pink':
    case 'tieba_red':
    case 'tieba_purple':
      return p.ColorStyle.vivid;
    case 'teal':
    case 'ocean':
    case 'amber':
    case 'rose':
    case 'violet':
    case 'tieba_black':
      return p.ColorStyle.tinted;
    default:
      return p.ColorStyle.soft;
  }
}

/// 可选的色彩风格（FlClash 外观卡片「色彩风格」一行使用）。
const appColorStyles = <p.ColorStyle>[
  p.ColorStyle.vivid,
  p.ColorStyle.tinted,
  p.ColorStyle.soft,
  p.ColorStyle.monochrome,
];

String colorStyleLabel(p.ColorStyle style) {
  switch (style) {
    case p.ColorStyle.vivid:
      return '鲜艳';
    case p.ColorStyle.tinted:
      return '着色';
    case p.ColorStyle.soft:
      return '柔和';
    case p.ColorStyle.monochrome:
      return '单色';
  }
}

/// 液态玻璃档位（null = 关闭；对应 `PrismApp.liquidGlass`）。
const appGlassModes = <({String label, p.LiquidGlassQuality? quality})>[
  (label: '关闭', quality: null),
  (label: '标准', quality: p.LiquidGlassQuality.standard),
  (label: '极致', quality: p.LiquidGlassQuality.ultra),
];

int glassModeIndexOf(p.LiquidGlassQuality? quality) =>
    quality == null ? 0 : (quality == p.LiquidGlassQuality.standard ? 1 : 2);

/// Prism 主题工厂：10 套种子色 × 明暗 → `prism_ui.ThemeData`。
///
/// 对齐 FlClash `watchAppTheme`：暗色用 elevated 配色抬升弹层/菜单表面，
/// 字体按平台 + 简中回退（`appFontFamilyFallback`），组件外观由 prism 组件自身决定。
p.ThemeData buildPrismTheme(
  String themeId,
  Brightness brightness, {
  p.ColorStyle? styleOverride,
  bool pureBlack = false,
}) {
  final option = themeOptionOf(themeId);
  final scheme = p.ColorScheme.fromSeed(
    seedColor: Color(option.seed),
    brightness: brightness,
    style: styleOverride ?? themeStyleOf(option.id),
  ).toPureBlack(pureBlack);
  return p.ThemeData(
    colorScheme: scheme,
    fontFamilyFallback: p.appFontFamilyFallback(
      platform: defaultTargetPlatform,
      locales: const [Locale('zh', 'CN')],
    ),
    elevatedColorScheme: brightness == Brightness.dark ? scheme.elevated : null,
  );
}
