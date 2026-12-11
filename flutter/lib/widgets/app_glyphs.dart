import 'dart:math' as math;

import 'package:prism_ui/icons/icons.dart';

/// 全应用自定义 Glyph 图标库（24×24 画布，笔画风格与 `Glyphs` 内置一致）。
///
/// prism 0.1.3 内置 `Glyphs` 只有约 20 个编辑/导航类图标；业务图标
/// （日历、云备份、登录、点赞等）在此按同一 `GlyphPolyline/GlyphBox/
/// GlyphArc` 体系补齐，替代所有 Material `Icons.*`。
abstract final class AppGlyphs {
  // ---- 分类贴纸（category_style.dart）----

  /// 扫书：翻开的书。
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
      GlyphVertex(12, 6.2),
    ], closed: true, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 6.2),
      GlyphVertex(12, 19),
    ], role: GlyphRole.detail),
  ]);

  /// 推书：拇指向上。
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
    ], closed: true, role: GlyphRole.line),
    GlyphBox(3.4, 10.5, 7.5, 19, 1.2, role: GlyphRole.line),
  ]);

  /// 排雷：警告三角 + 感叹号。
  static const warning = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 3.8, 0.9),
      GlyphVertex(21, 19.4, 0.9),
      GlyphVertex(3, 19.4, 0.9),
    ], closed: true, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 9.5),
      GlyphVertex(12, 14),
    ], role: GlyphRole.detail),
    GlyphCircle(12, 16.8, 0.4, solid: true, role: GlyphRole.detail),
  ]);

  /// 书评：带星标的评价气泡。
  static const review = Glyph([
    GlyphPolyline([
      GlyphVertex(4, 5.5, 1.6),
      GlyphVertex(20, 5.5, 1.6),
      GlyphVertex(20, 15.5, 1.6),
      GlyphVertex(10, 15.5),
      GlyphVertex(6, 19.5),
      GlyphVertex(6, 15.5),
      GlyphVertex(4, 15.5, 1.6),
    ], closed: true, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(8, 9),
      GlyphVertex(16, 9),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(8, 12),
      GlyphVertex(13, 12),
    ], role: GlyphRole.detail),
  ]);

  /// 讨论：双气泡。
  static const forum = Glyph([
    GlyphPolyline([
      GlyphVertex(3.5, 4.5, 1.4),
      GlyphVertex(15.5, 4.5, 1.4),
      GlyphVertex(15.5, 12, 1.4),
      GlyphVertex(8, 12),
      GlyphVertex(5, 15),
      GlyphVertex(5, 12),
      GlyphVertex(3.5, 12, 1.4),
    ], closed: true, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(18, 8.5, 1.2),
      GlyphVertex(20.5, 8.5, 1.2),
      GlyphVertex(20.5, 16, 1.2),
      GlyphVertex(19, 16),
      GlyphVertex(19, 19),
      GlyphVertex(16, 16),
      GlyphVertex(10.5, 16, 1.2),
    ], role: GlyphRole.detail),
  ]);

  /// 求书：问号。
  static const question = Glyph([
    GlyphArc(12, 8.6, 4.2, math.pi * 0.95, math.pi * 2.35,
        role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(15.4, 10.8),
      GlyphVertex(12, 13.6),
      GlyphVertex(12, 15.2),
    ], role: GlyphRole.line),
    GlyphCircle(12, 18.6, 0.5, solid: true, role: GlyphRole.detail),
  ]);

  /// 书签（卷首 / 兜底）。
  static const bookmark = Glyph([
    GlyphPolyline([
      GlyphVertex(6.5, 3.8, 0.8),
      GlyphVertex(17.5, 3.8, 0.8),
      GlyphVertex(17.5, 20.2),
      GlyphVertex(12, 16.2),
      GlyphVertex(6.5, 20.2),
    ], closed: true, role: GlyphRole.line),
  ]);

  // ---- 功能入口 / 页面动作 ----

  /// 网络浏览：地球（与 dock 一致）。
  static const globe = Glyph([
    GlyphCircle(12, 12, 8.2, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(3.8, 12),
      GlyphVertex(20.2, 12),
    ], role: GlyphRole.line),
    GlyphOval(8, 3.8, 16, 20.2, role: GlyphRole.line),
  ]);

  /// 名词解释：合上的词典。
  static const dictionary = Glyph([
    GlyphPolyline([
      GlyphVertex(5, 4.5, 1.2),
      GlyphVertex(19, 4.5, 1.2),
      GlyphVertex(19, 19.5, 1.2),
      GlyphVertex(5, 19.5, 1.2),
    ], closed: true, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(8.2, 4.5),
      GlyphVertex(8.2, 19.5),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(11.5, 9),
      GlyphVertex(16, 9),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(11.5, 12.5),
      GlyphVertex(16, 12.5),
    ], role: GlyphRole.detail),
  ]);

  /// 收藏：五角星（空心，与 dock 一致）。
  static const star = Glyph([
    GlyphPolyline(
      [
        GlyphVertex(12, 3.6),
        GlyphVertex(14.3, 9.2, 0.7),
        GlyphVertex(20.2, 9.6, 0.7),
        GlyphVertex(15.7, 13.4, 0.7),
        GlyphVertex(17.1, 19.2, 0.7),
        GlyphVertex(12, 16.1, 0.7),
        GlyphVertex(6.9, 19.2, 0.7),
        GlyphVertex(8.3, 13.4, 0.7),
        GlyphVertex(3.8, 9.6, 0.7),
        GlyphVertex(9.7, 9.2, 0.7),
      ],
      closed: true,
      role: GlyphRole.line,
    ),
  ]);

  /// 已收藏：实心五角星（SVG path 填充）。
  static const starFilled = Glyph([
    GlyphPath(
      'M12 3.6 L14.3 9.2 L20.2 9.6 L15.7 13.4 L17.1 19.2 '
      'L12 16.1 L6.9 19.2 L8.3 13.4 L3.8 9.6 L9.7 9.2 Z',
      solid: true,
      role: GlyphRole.body,
    ),
  ]);

  /// 数据/备份：圆柱数据库（与 dock 一致）。
  static const database = Glyph([
    GlyphOval(4.5, 3.5, 19.5, 9, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(4.5, 6.25),
      GlyphVertex(4.5, 17.75),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(19.5, 6.25),
      GlyphVertex(19.5, 17.75),
    ], role: GlyphRole.line),
    GlyphArc(12, 17.75, 7.5, 0, math.pi, role: GlyphRole.line),
  ]);

  /// 日历（年月筛选）。
  static const calendar = Glyph([
    GlyphBox(3.5, 5, 20.5, 20, 2, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(3.5, 9.5),
      GlyphVertex(20.5, 9.5),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(8, 3),
      GlyphVertex(8, 6.5),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(16, 3),
      GlyphVertex(16, 6.5),
    ], role: GlyphRole.detail),
    GlyphCircle(8.2, 13.5, 0.5, solid: true, role: GlyphRole.detail),
    GlyphCircle(12, 13.5, 0.5, solid: true, role: GlyphRole.detail),
    GlyphCircle(15.8, 13.5, 0.5, solid: true, role: GlyphRole.detail),
    GlyphCircle(8.2, 16.8, 0.5, solid: true, role: GlyphRole.detail),
    GlyphCircle(12, 16.8, 0.5, solid: true, role: GlyphRole.detail),
  ]);

  /// 漏斗（筛选摘要）。
  static const filter = Glyph([
    GlyphPolyline([
      GlyphVertex(3.5, 4.5, 0.6),
      GlyphVertex(20.5, 4.5, 0.6),
      GlyphVertex(14, 12),
      GlyphVertex(14, 19.5),
      GlyphVertex(10, 17.5),
      GlyphVertex(10, 12),
    ], closed: true, role: GlyphRole.line),
  ]);

  /// 加号（新建）。
  static const add = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 4.5),
      GlyphVertex(12, 19.5),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(4.5, 12),
      GlyphVertex(19.5, 12),
    ], role: GlyphRole.line),
  ]);

  /// 垃圾桶（删除）。
  static const trash = Glyph([
    GlyphPolyline([
      GlyphVertex(4, 6.5),
      GlyphVertex(20, 6.5),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(9, 6.5),
      GlyphVertex(9, 4.2, 0.8),
      GlyphVertex(15, 4.2, 0.8),
      GlyphVertex(15, 6.5),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(6, 6.5),
      GlyphVertex(7, 19.5, 1),
      GlyphVertex(17, 19.5, 1),
      GlyphVertex(18, 6.5),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(10, 10),
      GlyphVertex(10, 16),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(14, 10),
      GlyphVertex(14, 16),
    ], role: GlyphRole.detail),
  ]);

  /// 打开原帖 / 外链：方框 + 右上箭头。
  static const openInNew = Glyph([
    GlyphPolyline([
      GlyphVertex(19, 13.5),
      GlyphVertex(19, 18.5, 1.4),
      GlyphVertex(5.5, 18.5, 1.4),
      GlyphVertex(5.5, 5, 1.4),
      GlyphVertex(10.5, 5),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(13.5, 4.5),
      GlyphVertex(19.5, 4.5),
      GlyphVertex(19.5, 10.5),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(19.2, 4.8),
      GlyphVertex(11.5, 12.5),
    ], role: GlyphRole.line),
  ]);

  /// 保存/下载：托盘 + 向下箭头。
  static const download = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 3.5),
      GlyphVertex(12, 14),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(7.5, 10),
      GlyphVertex(12, 14.5, 0.5),
      GlyphVertex(16.5, 10),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(4, 16.5),
      GlyphVertex(4, 19.5, 1),
      GlyphVertex(20, 19.5, 1),
      GlyphVertex(20, 16.5),
    ], role: GlyphRole.line),
  ]);

  /// 恢复/上传：托盘 + 向上箭头。
  static const upload = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 14.5),
      GlyphVertex(12, 4),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(7.5, 8),
      GlyphVertex(12, 3.5, 0.5),
      GlyphVertex(16.5, 8),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(4, 16.5),
      GlyphVertex(4, 19.5, 1),
      GlyphVertex(20, 19.5, 1),
      GlyphVertex(20, 16.5),
    ], role: GlyphRole.line),
  ]);

  /// 历史恢复：逆时针圆箭头。
  static const restore = Glyph([
    GlyphArc(12, 12.5, 7.5, math.pi * 0.75, math.pi * 2.6,
        role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(4.2, 7.2),
      GlyphVertex(6.7, 10.4, 0.4),
      GlyphVertex(10, 8.2),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 8.5),
      GlyphVertex(12, 12.5),
      GlyphVertex(15, 14.5),
    ], role: GlyphRole.detail),
  ]);

  /// 刷新：顺时针圆箭头。
  static const refresh = Glyph([
    GlyphArc(12, 12, 7.5, math.pi * 1.75, math.pi * 1.6,
        role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(19.8, 16.8),
      GlyphVertex(17.3, 13.6, 0.4),
      GlyphVertex(14, 15.8),
    ], role: GlyphRole.line),
  ]);

  /// 云。
  static const cloud = Glyph([
    GlyphArc(8.2, 12.2, 4.4, math.pi * 0.5, math.pi * 1.62,
        role: GlyphRole.line),
    GlyphArc(13.2, 10.2, 5, math.pi * 1.05, math.pi * 2.02,
        role: GlyphRole.line),
    GlyphArc(17, 13.4, 3.6, math.pi * 1.5, math.pi * 0.5,
        role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(6.6, 16.4),
      GlyphVertex(17.6, 16.9),
    ], role: GlyphRole.line),
  ]);

  /// 云上传。
  static const cloudUpload = Glyph([
    GlyphArc(8.2, 11.2, 4.4, math.pi * 0.5, math.pi * 1.62,
        role: GlyphRole.line),
    GlyphArc(13.2, 9.2, 5, math.pi * 1.05, math.pi * 2.02,
        role: GlyphRole.line),
    GlyphArc(17, 12.4, 3.6, math.pi * 1.5, math.pi * 0.42,
        role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 20.5),
      GlyphVertex(12, 13),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(8.8, 15.8),
      GlyphVertex(12, 12.6, 0.4),
      GlyphVertex(15.2, 15.8),
    ], role: GlyphRole.detail),
  ]);

  /// 云下载。
  static const cloudDownload = Glyph([
    GlyphArc(8.2, 11.2, 4.4, math.pi * 0.5, math.pi * 1.62,
        role: GlyphRole.line),
    GlyphArc(13.2, 9.2, 5, math.pi * 1.05, math.pi * 2.02,
        role: GlyphRole.line),
    GlyphArc(17, 12.4, 3.6, math.pi * 1.5, math.pi * 0.42,
        role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 12.5),
      GlyphVertex(12, 20),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(8.8, 17.2),
      GlyphVertex(12, 20.4, 0.4),
      GlyphVertex(15.2, 17.2),
    ], role: GlyphRole.detail),
  ]);

  /// 检查更新：圆 + 向下箭头（系统更新语义）。
  static const systemUpdate = Glyph([
    GlyphCircle(12, 12, 8.2, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12, 7),
      GlyphVertex(12, 14.5),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(8.8, 11.8),
      GlyphVertex(12, 15, 0.4),
      GlyphVertex(15.2, 11.8),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(8.5, 17.2),
      GlyphVertex(15.5, 17.2),
    ], role: GlyphRole.detail),
  ]);

  /// 导入图片：相框 + 山与太阳。
  static const imageAdd = Glyph([
    GlyphBox(3.5, 4.5, 20.5, 19.5, 2, role: GlyphRole.line),
    GlyphCircle(8.5, 9.5, 1.6, role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(5.5, 17),
      GlyphVertex(10, 12.5, 0.5),
      GlyphVertex(13, 15.5),
      GlyphVertex(15.5, 13, 0.5),
      GlyphVertex(18.5, 17),
    ], role: GlyphRole.detail),
  ]);

  /// 登录：门 + 进入箭头。
  static const login = Glyph([
    GlyphPolyline([
      GlyphVertex(13, 4, 1.2),
      GlyphVertex(19.5, 4, 1.2),
      GlyphVertex(19.5, 20, 1.2),
      GlyphVertex(13, 20, 1.2),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(3.5, 12),
      GlyphVertex(14.5, 12),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(11, 8.5),
      GlyphVertex(14.8, 12, 0.4),
      GlyphVertex(11, 15.5),
    ], role: GlyphRole.line),
  ]);

  /// 退出登录：门 + 向外箭头。
  static const logout = Glyph([
    GlyphPolyline([
      GlyphVertex(11, 4, 1.2),
      GlyphVertex(4.5, 4, 1.2),
      GlyphVertex(4.5, 20, 1.2),
      GlyphVertex(11, 20, 1.2),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(9.5, 12),
      GlyphVertex(20.5, 12),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(17, 8.5),
      GlyphVertex(20.8, 12, 0.4),
      GlyphVertex(17, 15.5),
    ], role: GlyphRole.line),
  ]);

  /// 历史：时钟 + 逆时针箭头。
  static const history = Glyph([
    GlyphArc(12.5, 12.5, 7.5, math.pi * 0.8, math.pi * 2.62,
        role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(4.6, 7.6),
      GlyphVertex(7.1, 10.8, 0.4),
      GlyphVertex(10.4, 8.6),
    ], role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(12.5, 8.5),
      GlyphVertex(12.5, 12.5),
      GlyphVertex(15.5, 14.5),
    ], role: GlyphRole.detail),
  ]);

  /// 调色板（外观-主题色）。
  static const palette = Glyph([
    GlyphPolyline([
      GlyphVertex(3.5, 5.5, 1.8),
      GlyphVertex(20.5, 5.5, 1.8),
      GlyphVertex(20.5, 18.5, 1.8),
      GlyphVertex(3.5, 18.5, 1.8),
    ], closed: true, role: GlyphRole.line),
    GlyphCircle(8, 9.5, 1.3, role: GlyphRole.detail),
    GlyphCircle(12, 9.5, 1.3, role: GlyphRole.detail),
    GlyphCircle(16, 9.5, 1.3, role: GlyphRole.detail),
    GlyphCircle(8, 14, 1.3, role: GlyphRole.detail),
    GlyphCircle(12, 14, 1.3, role: GlyphRole.detail),
    GlyphCircle(16, 14, 1.3, role: GlyphRole.detail),
  ]);

  /// 图层（外观-导航栏样式）。
  static const layers = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 3.6, 0.8),
      GlyphVertex(20.4, 8, 0.8),
      GlyphVertex(12, 12.4, 0.8),
      GlyphVertex(3.6, 8, 0.8),
    ], closed: true, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(3.6, 12),
      GlyphVertex(12, 16.4, 0.8),
      GlyphVertex(20.4, 12),
    ], role: GlyphRole.detail),
    GlyphPolyline([
      GlyphVertex(3.6, 16),
      GlyphVertex(12, 20.4, 0.8),
      GlyphVertex(20.4, 16),
    ], role: GlyphRole.detail),
  ]);

  /// 液态玻璃（外观-玻璃档位）。
  static const liquidGlass = Glyph([
    GlyphCircle(9.2, 9.2, 6, role: GlyphRole.line),
    GlyphCircle(14.8, 14.8, 6, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(5.6, 9.2),
      GlyphVertex(9.2, 9.2),
    ], role: GlyphRole.detail),
  ]);

  /// 太阳（预览/亮度语义，备用）。
  static const sun = Glyph([
    GlyphCircle(12, 12, 4.2, role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(12, 2.8), GlyphVertex(12, 5)], role: GlyphRole.detail),
    GlyphPolyline([GlyphVertex(12, 19), GlyphVertex(12, 21.2)], role: GlyphRole.detail),
    GlyphPolyline([GlyphVertex(2.8, 12), GlyphVertex(5, 12)], role: GlyphRole.detail),
    GlyphPolyline([GlyphVertex(19, 12), GlyphVertex(21.2, 12)], role: GlyphRole.detail),
    GlyphPolyline([GlyphVertex(5.5, 5.5), GlyphVertex(7, 7)], role: GlyphRole.detail),
    GlyphPolyline([GlyphVertex(17, 17), GlyphVertex(18.5, 18.5)], role: GlyphRole.detail),
    GlyphPolyline([GlyphVertex(18.5, 5.5), GlyphVertex(17, 7)], role: GlyphRole.detail),
    GlyphPolyline([GlyphVertex(7, 17), GlyphVertex(5.5, 18.5)], role: GlyphRole.detail),
  ]);

  /// 已导入：实心圆 + 对勾。
  static const checkCircle = Glyph([
    GlyphCircle(12, 12, 8.2, role: GlyphRole.line),
    GlyphPolyline([
      GlyphVertex(8, 12.2),
      GlyphVertex(11, 15.2, 0.4),
      GlyphVertex(16, 9.2),
    ], role: GlyphRole.line),
  ]);
}
