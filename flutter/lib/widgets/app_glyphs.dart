import 'dart:math' as math;

import 'package:prism_ui/icons/icons.dart';

/// 全应用自定义 Glyph 图标库（24×24 画布）。
///
/// 几何与角色（body/detail/line）逐枚对齐 FlClash `lib/ui/icons/app_glyphs.dart`
/// （GPL-3.0，见仓库 LICENSE/NOTICE）：外轮廓默认 body（选中实心填充），
/// 内部笔画 detail（填充时镂空），独立笔画 line（填充时加粗）。
/// 业务独有图标（日历、登录、分类贴纸等）按同一笔画语言补齐。
abstract final class AppGlyphs {
  // ---- 分类贴纸（category_style.dart）----

  /// 扫书：翻开的书（FlClash profiles 文档形 + 书脊）。
  static const bookOpen = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 6.2),
      GlyphVertex(8.5, 4.6, 0.5),
      GlyphVertex(3.5, 5.4, 0.5),
      GlyphVertex(3.5, 18.2, 0.5),
      GlyphVertex(8.5, 17.4, 0.5),
      GlyphVertex(12, 19, 0.5),
      GlyphVertex(15.5, 17.4, 0.5),
      GlyphVertex(20.5, 18.2, 0.5),
      GlyphVertex(20.5, 5.4, 0.5),
      GlyphVertex(15.5, 4.6, 0.5),
    ], closed: true),
    GlyphPolyline([
      GlyphVertex(12, 6.2),
      GlyphVertex(12, 19),
    ], role: GlyphRole.detail),
  ]);

  /// 推书：拇指向上（FlClash 笔画语言）。
  static const thumbUp = Glyph([
    GlyphPolyline([
      GlyphVertex(7.5, 10.5),
      GlyphVertex(11, 4.2, 0.8),
      GlyphVertex(12.8, 4.8, 0.6),
      GlyphVertex(12.8, 9.2),
      GlyphVertex(18.6, 9.2, 0.8),
      GlyphVertex(19.6, 10.6, 0.6),
      GlyphVertex(18.2, 18.2, 0.8),
      GlyphVertex(7.5, 18.8),
    ], closed: true),
    GlyphBox(3.4, 10.5, 7.5, 19, 1.2, role: GlyphRole.line),
  ]);

  /// 排雷：FlClash warning 同款圆角三角 + 实心点。
  static const warning = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 1.6, 3),
      GlyphVertex(21.9, 20.3, 2.5),
      GlyphVertex(2.1, 20.3, 2.5),
    ], closed: true),
    GlyphPolyline([
      GlyphVertex(12, 9),
      GlyphVertex(12, 12.1),
    ], role: GlyphRole.detail),
    GlyphCircle(12, 16.2, 1.4, role: GlyphRole.detail, solid: true),
  ]);

  /// 书评：FlClash language 气泡形 + 文字行。
  static const review = Glyph([
    GlyphPolyline([
      GlyphVertex(3.2, 3.9, 3),
      GlyphVertex(20.8, 3.9, 3),
      GlyphVertex(20.8, 17.5, 3),
      GlyphVertex(10, 17.5, 0.8),
      GlyphVertex(6.2, 21, 0.6),
      GlyphVertex(6.2, 17.5, 0.6),
      GlyphVertex(3.2, 17.5, 3),
    ], closed: true),
    GlyphPolyline([
      GlyphVertex(7.5, 8.5),
      GlyphVertex(16.5, 8.5),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(7.5, 12.5),
      GlyphVertex(13.5, 12.5),
    ], role: GlyphRole.detail),
  ]);

  /// 讨论：双气泡（FlClash 圆角语言）。
  static const forum = Glyph([
    GlyphPolyline([
      GlyphVertex(3.5, 4.5, 1.4),
      GlyphVertex(15.5, 4.5, 1.4),
      GlyphVertex(15.5, 12, 1.4),
      GlyphVertex(8, 12),
      GlyphVertex(5, 15),
      GlyphVertex(5, 12),
      GlyphVertex(3.5, 12, 1.4),
    ], closed: true),
    GlyphPolyline([
      GlyphVertex(18, 8.5, 1.2),
      GlyphVertex(20.5, 8.5, 1.2),
      GlyphVertex(20.5, 16, 1.2),
      GlyphVertex(19, 16),
      GlyphVertex(19, 19),
      GlyphVertex(16, 16),
      GlyphVertex(10.5, 16, 1.2),
    ], role: GlyphRole.line),
  ]);

  /// 求书：问号（body 轮廓 + 实心点）。
  static const question = Glyph([
    GlyphPath(
      'M7.8 8.5 C7.8 3 16.2 3 16.2 8.5 C16.2 11.8 12 11.7 12 15',
      role: GlyphRole.line,
    ),
    GlyphCircle(12, 19.1, 1.1, solid: true, role: GlyphRole.detail),
  ]);

  /// 书签（卷首 / 兜底）。
  static const bookmark = Glyph([
    GlyphPolyline([
      GlyphVertex(6.5, 3.8, 0.8),
      GlyphVertex(17.5, 3.8, 0.8),
      GlyphVertex(17.5, 20.2),
      GlyphVertex(12, 16.2),
      GlyphVertex(6.5, 20.2),
    ], closed: true),
  ]);

  // ---- 功能入口 / 页面动作（FlClash 同款几何）----

  /// 网络浏览：FlClash proxies 地球。
  static const globe = Glyph([
    GlyphCircle(12, 12, 8.8),
    GlyphOval(8.2, 3.2, 15.8, 20.8, role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(3.2, 12),
      GlyphVertex(20.8, 12),
    ], role: GlyphRole.detail),
  ]);

  /// 名词解释：FlClash profiles 文档 + 文字行。
  static const dictionary = Glyph([
    GlyphPolyline([
      GlyphVertex(5, 3, 2.5),
      GlyphVertex(13.5, 3, 1),
      GlyphVertex(19, 8.5, 1),
      GlyphVertex(19, 21, 2.5),
      GlyphVertex(5, 21, 2.5),
    ], closed: true),
    GlyphPolyline([
      GlyphVertex(13.5, 3.2),
      GlyphVertex(13.5, 8.5, 1.5),
      GlyphVertex(18.8, 8.5),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(8.5, 12.5),
      GlyphVertex(15.5, 12.5),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(8.5, 16),
      GlyphVertex(13, 16),
    ], role: GlyphRole.detail),
  ]);

  /// 收藏：FlClash star 圆角五角星。
  static const star = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 3.2, 1.2),
      GlyphVertex(14.41, 9.48, 0.6),
      GlyphVertex(21.13, 9.83, 1.2),
      GlyphVertex(15.9, 14.07, 0.6),
      GlyphVertex(17.64, 20.57, 1.2),
      GlyphVertex(12, 16.9, 0.6),
      GlyphVertex(6.36, 20.57, 1.2),
      GlyphVertex(8.1, 14.07, 0.6),
      GlyphVertex(2.87, 9.83, 1.2),
      GlyphVertex(9.59, 9.48, 0.6),
    ], closed: true),
  ]);

  /// 已收藏：同一星形实心填充。
  static const starFilled = Glyph([
    GlyphPath(
      'M12 3.2 L14.41 9.48 L21.13 9.83 L15.9 14.07 L17.64 20.57 '
      'L12 16.9 L6.36 20.57 L8.1 14.07 L2.87 9.83 L9.59 9.48 Z',
      solid: true,
      role: GlyphRole.body,
    ),
  ]);

  /// 数据/备份：FlClash resources 双层资源盒。
  static const database = Glyph([
    GlyphBox(3, 3.5, 21, 8.5, 1.8),
    GlyphBox(4.5, 10.8, 19.5, 20.5, 2.2),
    GlyphPolyline([
      GlyphVertex(10, 14.2),
      GlyphVertex(14, 14.2),
    ], role: GlyphRole.detail),
  ]);

  /// 日历（年月筛选，业务独有）。
  static const calendar = Glyph([
    GlyphBox(3.5, 5, 20.5, 20, 2),
    GlyphPolyline([
      GlyphVertex(3.5, 9.5),
      GlyphVertex(20.5, 9.5),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(8, 3),
      GlyphVertex(8, 6.5),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(16, 3),
      GlyphVertex(16, 6.5),
    ], role: GlyphRole.line),
    GlyphCircle(8.2, 13.5, 0.5, solid: true, role: GlyphRole.detail),
    GlyphCircle(12, 13.5, 0.5, solid: true, role: GlyphRole.detail),
    GlyphCircle(15.8, 13.5, 0.5, solid: true, role: GlyphRole.detail),
    GlyphCircle(8.2, 16.8, 0.5, solid: true, role: GlyphRole.detail),
    GlyphCircle(12, 16.8, 0.5, solid: true, role: GlyphRole.detail),
  ]);

  /// 漏斗：FlClash filter 三横线。
  static const filter = Glyph([
    GlyphPolyline([
      GlyphVertex(4, 7),
      GlyphVertex(20, 7),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(7, 12),
      GlyphVertex(17, 12),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(10, 17),
      GlyphVertex(14, 17),
    ], role: GlyphRole.line),
  ]);

  /// 加号：FlClash add。
  static const add = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 5),
      GlyphVertex(12, 19),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(5, 12),
      GlyphVertex(19, 12),
    ], role: GlyphRole.line),
  ]);

  /// 垃圾桶：FlClash delete。
  static const trash = Glyph([
    GlyphPolyline([
      GlyphVertex(5.8, 6.8),
      GlyphVertex(18.2, 6.8),
      GlyphVertex(17.2, 21, 2.5),
      GlyphVertex(6.8, 21, 2.5),
    ], closed: true),
    GlyphPolyline([
      GlyphVertex(10, 10.5),
      GlyphVertex(10, 17.5),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(14, 10.5),
      GlyphVertex(14, 17.5),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(3.8, 6.8),
      GlyphVertex(20.2, 6.8),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(9, 6.8),
      GlyphVertex(9, 3.2, 1.4),
      GlyphVertex(15, 3.2, 1.4),
      GlyphVertex(15, 6.8),
    ], role: GlyphRole.line),
  ]);

  /// 打开原帖 / 外链：FlClash openExternal。
  static const openInNew = Glyph([
    GlyphBox(3, 3, 21, 21, 3),
    GlyphPolyline([
      GlyphVertex(7.6, 16.4),
      GlyphVertex(16.4, 7.6),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(11, 7.6),
      GlyphVertex(16.4, 7.6, 0.4),
      GlyphVertex(16.4, 13),
    ], role: GlyphRole.detail),
  ]);

  /// 保存/下载：FlClash arrowDown。
  static const download = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 5),
      GlyphVertex(12, 19),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(5.5, 12.5),
      GlyphVertex(12, 19, 0.4),
      GlyphVertex(18.5, 12.5),
    ], role: GlyphRole.line),
  ]);

  /// 恢复/上传：FlClash upload 托盘 + 向上箭头。
  static const upload = Glyph([
    GlyphPolyline([
      GlyphVertex(4.5, 16.4),
      GlyphVertex(4.5, 20, 2.2),
      GlyphVertex(19.5, 20, 2.2),
      GlyphVertex(19.5, 16.4),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 15.4),
      GlyphVertex(12, 3.5),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(8.2, 7.3),
      GlyphVertex(12, 3.5, 0.4),
      GlyphVertex(15.8, 7.3),
    ], role: GlyphRole.line),
  ]);

  /// 历史恢复与导入历史：FlClash autoCheckUpdate 时钟 + 更新箭头。
  static const restore = Glyph([
    GlyphArc(12, 12, 8.2, 0, math.pi * 1.75, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(17.8, 6.2),
      GlyphVertex(20.2, 8.4),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(20.2, 3.8),
      GlyphVertex(20.2, 8.4, 0.4),
      GlyphVertex(15.6, 8.4),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 8),
      GlyphVertex(12, 12, 0.6),
      GlyphVertex(14.6, 13.6),
    ], role: GlyphRole.line),
  ]);

  /// 刷新：FlClash refresh。
  static const refresh = Glyph([
    GlyphArc(
      12,
      12,
      7.78,
      math.pi * 0.19,
      math.pi * 1.666,
      role: GlyphRole.line,
    ),
    GlyphPolyline([
      GlyphVertex(19, 5),
      GlyphVertex(19, 8.6, 0.4),
      GlyphVertex(15.4, 8.6),
    ], role: GlyphRole.line),
  ]);

  static const _cloudOutline = GlyphPath(
    'M7 19.4A4.2 4.2 0 0 1 5.06 11.47A6 6 0 1 1 16.95 9.83'
    'A4.8 4.8 0 0 1 16.4 19.4Z',
  );

  /// 云（FlClash cloudDownload 轮廓）。
  static const cloud = Glyph([_cloudOutline]);

  /// 云上传：轮廓 + 向上箭头（FlClash 笔画语言）。
  static const cloudUpload = Glyph([
    _cloudOutline,
    GlyphPolyline([
      GlyphVertex(12, 16),
      GlyphVertex(12, 8.4),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(9, 11.4),
      GlyphVertex(12, 8.4, 0.4),
      GlyphVertex(15, 11.4),
    ], role: GlyphRole.detail),
  ]);

  /// 云下载：FlClash cloudDownload。
  static const cloudDownload = Glyph([
    _cloudOutline,
    GlyphPolyline([
      GlyphVertex(12, 8.4),
      GlyphVertex(12, 16),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(9, 13),
      GlyphVertex(12, 16, 0.4),
      GlyphVertex(15, 13),
    ], role: GlyphRole.detail),
  ]);

  /// 检查更新：FlClash updateChannel 分支形。
  static const systemUpdate = Glyph([
    GlyphCircle(7, 5.6, 2.2),
    GlyphCircle(7, 18.4, 2.2),
    GlyphCircle(17, 7.4, 2.2),
    GlyphPolyline([
      GlyphVertex(7, 7.8),
      GlyphVertex(7, 16.2),
    ], role: GlyphRole.line),
    GlyphPath('M17 9.6C17 13.4 7 12 7 16.2', role: GlyphRole.line),
  ]);

  /// 导入图片：FlClash iconTile 相框 + 山与太阳。
  static const imageAdd = Glyph([
    GlyphBox(3, 3, 21, 21, 5),
    GlyphPolyline([
      GlyphVertex(5.6, 16.8),
      GlyphVertex(9.6, 12.8, 0.8),
      GlyphVertex(12.8, 16, 0.8),
      GlyphVertex(14.6, 14.2, 0.8),
      GlyphVertex(18.4, 18),
    ], role: GlyphRole.detail),
    GlyphCircle(15.2, 8.8, 1.5, role: GlyphRole.detail, solid: true),
  ]);

  /// 登录：FlClash lockOpen 开锁形（进入语义）。
  static const login = Glyph([
    GlyphBox(5, 10.5, 19, 20.8, 2.5),
    GlyphPath('M8.5 10.5V7A3.5 3.5 0 0 1 15.5 7', role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 14.4),
      GlyphVertex(12, 17),
    ], role: GlyphRole.detail),
  ]);

  /// 退出登录：FlClash lock 闭锁形。
  static const logout = Glyph([
    GlyphBox(5, 10.5, 19, 20.8, 2.5),
    GlyphPath('M8.5 10.5V7A3.5 3.5 0 0 1 15.5 7V10.5', role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 14.4),
      GlyphVertex(12, 17),
    ], role: GlyphRole.detail),
  ]);

  /// 调色板：FlClash palette。
  static const palette = Glyph([
    GlyphPath(
      'M20.59 13.9A8.8 8.8 0 1 0 13.9 20.59A1.2 1.2 0 0 0 14.83 19.28'
      'A4 4 0 0 1 19.28 14.83A1.2 1.2 0 0 0 20.59 13.9Z',
    ),
    GlyphCircle(7.54, 13.89, 1.4, role: GlyphRole.detail, solid: true),
    GlyphCircle(7.96, 9.32, 1.4, role: GlyphRole.detail, solid: true),
    GlyphCircle(12, 7.15, 1.4, role: GlyphRole.detail, solid: true),
    GlyphCircle(16.04, 9.32, 1.4, role: GlyphRole.detail, solid: true),
  ]);

  /// 图层：FlClash layers。
  static const layers = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 3, 1.5),
      GlyphVertex(20.8, 7.6, 1.2),
      GlyphVertex(12, 12.2, 1.5),
      GlyphVertex(3.2, 7.6, 1.2),
    ], closed: true),
    GlyphPolyline([
      GlyphVertex(3.2, 12),
      GlyphVertex(12, 16.6, 1.5),
      GlyphVertex(20.8, 12),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(3.2, 16.4),
      GlyphVertex(12, 21, 1.5),
      GlyphVertex(20.8, 16.4),
    ], role: GlyphRole.line),
  ]);

  /// 液态玻璃：FlClash liquidGlass 水滴。
  static const liquidGlass = Glyph([
    GlyphPath(
      'M12 3.4C14.6 6.2 18.4 10.2 18.4 14.4A6.4 6.4 0 0 1 5.6 14.4'
      'C5.6 10.2 9.4 6.2 12 3.4Z',
    ),
    GlyphArc(
      12,
      14.4,
      3.4,
      math.pi * 0.6,
      math.pi * 0.36,
      role: GlyphRole.detail,
    ),
  ]);

  /// 太阳：FlClash sun。
  static const sun = Glyph([
    GlyphCircle(12, 12, 4),
    GlyphPolyline([
      GlyphVertex(12, 2.9),
      GlyphVertex(12, 4.4),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 19.6),
      GlyphVertex(12, 21.1),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(2.9, 12),
      GlyphVertex(4.4, 12),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(19.6, 12),
      GlyphVertex(21.1, 12),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(5.57, 5.57),
      GlyphVertex(6.63, 6.63),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(18.43, 5.57),
      GlyphVertex(17.37, 6.63),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(5.57, 18.43),
      GlyphVertex(6.63, 17.37),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(18.43, 18.43),
      GlyphVertex(17.37, 17.37),
    ], role: GlyphRole.line),
  ]);

  /// 已导入：FlClash checkCircle。
  static const checkCircle = Glyph([
    GlyphCircle(12, 12, 8.8),
    GlyphPolyline([
      GlyphVertex(7.59, 12.3),
      GlyphVertex(10.49, 15.2),
      GlyphVertex(16.41, 8.79),
    ], role: GlyphRole.detail),
  ]);
}
