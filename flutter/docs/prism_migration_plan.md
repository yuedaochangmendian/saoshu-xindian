# 扫书新典 Flutter → `prism_ui` 全面替换方案（Blueprint）

- 日期：2026-12-11（Asia/Hong_Kong）
- 目标仓库：`E:\hu\work\app\flutter`（docs 路径：`flutter/docs/prism_migration_plan.md`）
- 依据：`flutter/docs/prism_ui_audit.md`（t1 只读审计）＋本地 `prism_ui` 源码快照 `E:\dsh\.tmp\prism_ui`（commit `d0cc183`，pub 0.1.3 之后的 main）
- 本交付物：仅本文，**不修改任何 Dart 文件**；实施由后续任务按第 5 节波次执行
- 状态：可执行方案；含 3 个需要用户/设计确认的开放项（第 8 节），不阻塞前 4 个波次

---

## 0. 先决澄清与已确认决策

### 0.1 前提纠正（必须先统一，否则方案会跑偏）

| 任务书中的描述 | 核实结果 | 对方案的影响 |
| --- | --- | --- |
| `prism_ui_kit` | 实际目标是 **FlClash 的 `prism_ui`**（`chen08209/prism_ui`），API、主题、组件完全不同 | 本方案只针对 `package:prism_ui/prism_ui.dart`，依赖写 `prism_ui: ^0.1.3` |
| neo-brutalist「无阴影/无模糊/无 Material」 | 这是 pub.dev `prism_ui_kit` 的风格；`prism_ui` 官方定位是 **iOS 风格 + LiquidGlass 毛玻璃 + 连续超椭圆**，README 明确「Built on Flutter's widgets alone, with no Material or Cupertino underneath」 | 不是「去掉阴影模糊」，而是**用 prism 自己的玻璃/表面层级替换 Bettbox 自定义 `CustomPainter+BoxShadow` dock**；玻璃效果应保留（`PrismApp.liquidGlass`） |
| 「5 套主题」 | `lib/theme.dart:3` 注释写「五套主题」，但 `appThemes` 实际有 **10 项**（5 套基础色 + 5 套 TiebaLite 官方色），且每项都有明暗两态 → **20 个有效主题组合** | 映射表按 10 项全量给出；`theme_id` 持久化值原样保留，不做数据迁移 |

### 0.2 已确认决策（CAPTAIN / 用户）

| ID | 决策 | 依据 |
| --- | --- | --- |
| D0 | **接受 GPL-3.0**，以 `chen08209/prism_ui` 为唯一实现目标；MIT 版 `prism_ui_kit` 不再作为主方案或备选实现 | 用户已明确选择；captain 已核实 LICENSE `spdx_id = GPL-3.0`、最新 tag `v0.1.3` |
| D1 | 合规待办保留在方案与发布说明中：补 `LICENSE`/`NOTICE`、说明源码义务；**t7 只准备发布物，不代用户发布** | 同上 |
| D2 | 采用**渐进式迁移 + 临时 Material 兼容桥**，不做一次性大爆炸重写 | 审计 R2/R3；9k 行应用、页面状态与平台通道敏感 |
| D3 | 全局 dock 采用 `p.NavigationDock` + 5 个自定义 `Glyph` + 外壳层 `AnimatedSlide` 包装；保留滚动隐藏 | 第 3 节决策矩阵 |
| D4 | 依赖使用 pub `^0.1.3`，不走 path/submodule；仅当必须修补触感时才 vendor 并固定 commit | 审计 R15 |

---

## 1. 主题映射：10 套种子色 × 明暗 → Prism tokens

### 1.1 `themeId → (seed, ColorStyle)` 映射表

`lib/theme.dart` 的 `AppThemeOption(id, label, seed)` 数据保持不变；新增 `themeStyleOf(String id) → p.ColorStyle`。**一期统一用 `soft`**，因为现有 M3 `ColorScheme.fromSeed` 就是「中性表面 + 柔和色点」，视觉差最小且完全可逆；二期可按表右列微调，逐项人工对比后再改。

| id | label | seed | 一期 style | 二期可选微调 | 暗色处理 |
| --- | --- | --- | --- | --- | --- |
| `teal` | 松石绿 | `0xFF009688` | `soft` | — | 同 seed + `brightness: dark` |
| `ocean` | 海盐蓝 | `0xFF1E88E5` | `soft` | `vivid`（强调色更突出） | 同上 |
| `amber` | 琥珀棕 | `0xFFA66A2E` | `soft` | `tinted`（暖色氛围） | 同上 |
| `rose` | 樱雾粉 | `0xFFC75B7A` | `soft` | `tinted` | 同上 |
| `violet` | 暮云紫 | `0xFF7E57C2` | `soft` | — | 同上 |
| `tieba_blue` | 深海蓝 | `0xFF4477E0` | `soft` | `vivid`（贴近 TiebaLite 识别色） | 同上 |
| `tieba_pink` | 少女粉 | `0xFFFF9A9E` | `soft` | `tinted` | 同上 |
| `tieba_red` | 新年红 | `0xFFC51100` | `soft` | `tinted` | 同上 |
| `tieba_purple` | 星空紫 | `0xFF512DA8` | `soft` | — | 同上 |
| `tieba_black` | 高级黑 | `0xFF171717` | `soft` | `monochrome`（去色，与命名一致） | 同上；暗态与 `soft` 差异小，需实机对比 |

主题工厂（示意，非业务代码）：保留 `buildTheme` 仅供兼容桥使用，新增

```
p.ThemeData(
  colorScheme: p.ColorScheme.fromSeed(
    seedColor: Color(option.seed),
    brightness: brightness,
    style: themeStyleOf(option.id),
  ),
)
```

`p.PrismApp` 继续接收 `themeMode: p.ThemeMode.system`，`theme`/`darkTheme` 分别用 `light`/`dark` 调用；`themeId` 与 `haptic_enabled` 等 SharedPreferences 键**不变**。

### 1.2 旧主题槽位 → Prism token 映射

prism `ThemeData` 没有 `appBarTheme/cardTheme/inputDecorationTheme/...` 子主题槽位；下表是逐项落点，迁移时逐条删除旧配置。

| 现有（`lib/theme.dart:26-77`） | Prism 落点 | 迁移动作 |
| --- | --- | --- |
| `ColorScheme.fromSeed`（material） | `p.ColorScheme.fromSeed(seedColor, brightness, style)` | 类型切换；角色名（`surface`、`surfaceContainer*`、`outlineVariant`、`errorContainer`、`onSurfaceVariant` 等）基本一致，`scheme.xxx` 访问可保留但类型变 prism |
| `ThemeData(useMaterial3, colorScheme, ...)` | `p.ThemeData(colorScheme: ...)` | `useMaterial3` 删除；`platform`/`visualDensity`/`tapTargetSize` 用 prism 默认值 |
| `scaffoldBackgroundColor: scheme.surfaceContainer` | `p.SurfaceLevel.page.colorOf(scheme)` | `p.ThemeData` 默认值已等价；页面根用 `p.Surface`/`p.PrismScaffold` |
| `AppBarTheme(backgroundColor, surfaceTintColor, elevation: 0)` | `p.AppBar` 透明 + `p.ScaffoldBar` 浮动底衬（`SurfaceLevel.page`） | 整块删除；不要试图给 prism `ThemeData` 塞子主题 |
| `AppBarTheme.titleTextStyle(19/700)` | `p.AppTextStyle.title3`（20/25，`emphasized: true`） | 19→20 是可接受的一档上移；大标题页可用 `pageTitle`(24/30) |
| `cardTheme.shape: BorderRadius.circular(20)` | `p.AppShape.lg` / `p.AppCorner.lg`（20） | `p.Card` 默认超椭圆；分组行用 `listGroup`(26) |
| `cardTheme.color`（亮 `surfaceContainerLow` / 暗 `surfaceContainerHigh`） | `p.SurfaceLevel.card`（亮 `surfaceBright` / 暗 `surfaceContainer`）或 `block`（亮 `surfaceContainer` / 暗 `surfaceContainerHigh`） | 优先跟随 prism 默认；仅在视觉对比不合格时用 `p.Card.fill` 指定旧角色，暗色旧值对应 `SurfaceLevel.block` |
| `inputDecorationTheme(filled, radius 26, padding 16/10)` | `p.TextField` / `p.SearchField` + `p.AppShape.input` / `AppCorner.full` | 无全局槽位；统一在共享工厂设置，禁止逐页复制样式 |
| `filledButtonTheme(radius 26)` | `p.FilledButton` 默认胶囊 | 删除 |
| `chipTheme(radius 11)` | `p.Chip` / `p.TonalChip` 默认 | 删除；分类贴纸色由 `CategoryStyle` 提供 `color/foregroundColor` |
| `snackBarTheme(behavior: floating)` | `p.BannerHost.show(text, level: ...)` | `PrismApp` 已内置 `BannerHost`；`bannerTopInset`/`stackedBanners` 可调 |
| `dividerTheme(outlineVariant, 1)` | `p.Divider` | 删除主题配置，用组件默认 |
| `Theme.of(context).brightness`（`category_style.dart:...`） | `context.colorScheme.brightness` 或 `p.Theme.of(context).brightness` | 类型必须切到 prism |
| `Colors.*`（material 常量） | `context.colorScheme.*` 语义角色；纯黑用 `Color(0xFF000000)` | 避免为常量引入 material import |

### 1.3 字号阶梯映射（不要机械 1:1 替换）

| 现有字号 | 建议 Prism token | 说明 |
| --- | --- | --- |
| 10 / 11 | `caption2`(11/13) | 10 上移到 11，保证可读性 |
| 12 | `caption1`(12/16) | 直接对应 |
| 13 / 14 | `footnote`(13/18) | 14 下调一档，需看行高 |
| 15 | `subheadline`(15/20) | 直接对应 |
| 16 | `callout`(16/21) | 直接对应 |
| 17 | `body`(17/22) | 直接对应 |
| 19 / 700 | `title3`(20/25, emphasized) | 原 AppBar 标题 |
| 22 / 23 | `title2`(22/28) / `pageTitle`(24/30) | 页面大标题二选一，同一层级全应用统一 |
| 自定义字号必须保留时 | `p.AppTextStyle.custom(...)` | 只在少数装饰性文本使用，写入例外清单 |

### 1.4 三件套接入（缺一即运行时 assert）

1. `PrismApp.builder` 内提供 `p.ViewScope(size: size, isMobile: size.width < 600, child: child!)`（照 README quick start）。
2. 新增 `lib/l10n/prism_ui_zh.dart`：`ZhUiLocalizations implements p.UiLocalizations` + `static const delegate = LocalizationsDelegate<UiLocalizations>(...)`，注册到 `PrismApp.localizationsDelegates`，`supportedLocales` 加 `Locale('zh', 'CN')`。
3. 20 个 getter 建议中文文案：`back 返回`、`cancel 取消`、`clearSearch 清空搜索`、`close 关闭`、`copy 复制`、`cut 剪切`、`dialog 对话框`、`hidePassword 隐藏密码`、`more 更多`、`noSearchResults 没有搜索结果`、`paste 粘贴`、`reset 重置`、`select 选择`、`search 搜索`、`selectAll 全选`、`showLess 收起`、`showMore 展开`、`showPassword 显示密码`、`sort 排序`、`submit 提交`。
4. `p.showFloatingDialog` 的 `barrierLabel` 会读 `UiLocalizations.of(context)`；`p.showSheet` 会读 `context.isMobileView`（依赖 ViewScope），因此**两者必须在三件套之下调用**。

### 1.5 过渡期 Material 兼容桥（D2 的核心）

`PrismApp` 是 `WidgetsApp`，不含 `material.Theme` / `ScaffoldMessenger` / Material 本地化。若直接把现有 Material 页面挂到 `PrismApp` 下，`Theme.of(context)`、`SnackBar`、`BackButton` tooltip 会运行时失败。因此在 W2–W7 期间新增**临时** `lib/widgets/legacy_material_bridge.dart`，包裹尚未迁移的子树，提供：

- `material.Theme(data: <旧 buildTheme 结果>)`：让未迁移页面继续取到 material `ThemeData`；
- `material.ScaffoldMessenger`：让遗留 `SnackBar` 仍可工作；
- `DefaultTextStyle`：补 WidgetsApp 不提供的 Material 默认文本样式；
- `Localizations(Delegates: GlobalMaterialLocalizations/GlobalWidgetsLocalizations/GlobalCupertinoLocalizations)`：需临时给 `pubspec.yaml` 增加 `flutter_localizations: sdk: flutter`。

桥的生命周期严格受控：每迁移完一个页面就从该页面路径移除对桥的依赖；**W7 删除该文件、删除 `buildTheme`、并在确认无任何 Material 依赖后移除 `flutter_localizations` 与 `uses-material-design: true`**。桥内不允许新增业务逻辑。

---

## 2. 组件替换规则

### 2.1 import 策略（统一约定，避免同名 API 冲突）

```dart
// 迁移后页面的标准头
import 'package:flutter/widgets.dart';                    // 安全基座
import 'package:prism_ui/prism_ui.dart' as p;             // 统一前缀，禁止无前缀混用
// 仅过渡期/确需，精确 show，禁止整包导入 material.dart
import 'package:flutter/material.dart'
    show Icons, RefreshIndicator, ExpansionTile;
```

- 来自 `flutter/widgets.dart`、`dart:ui`、`painting` 的可原样保留：`Icon`/`IconData`、`Navigator`、`ListView`/`GridView`、`Dismissible`、`PageView`、`InteractiveViewer`、`Image`、`WidgetSpan`、`NotificationListener`、`AnimatedSwitcher`/`FadeTransition`/`SlideTransition`、`IndexedStack`、`Stack`/`Positioned`、`Column`/`Row`、`SafeArea`、`ScrollController`、`TextEditingController`、`FocusNode`、`GestureDetector`、`ClipRRect`、`Text`/`TextStyle`/`Color`。
- **必须改名或前缀**：`Theme`/`ThemeData`、`ColorScheme`、`Scaffold`/`AppBar`、`Card`、`Chip`、`Switch`、`Checkbox`、`TextField`、`Divider`、`IconButton`、`FilledButton`/`OutlinedButton`/`TextButton`、`NavigationBar`、`AlertDialog`、`SnackBar`、`CircularProgressIndicator`/`LinearProgressIndicator`、`MaterialPageRoute`、`ListTile`、`ExpansionTile`、`RefreshIndicator` 等。
- `Icons.*` 常量只在 material 包中：若使用 `p.NavigationBar`（方案 B）或 `p.AppBarActionButton(icon: ...)`，用 `show Icons` 精确引入 `Icon(Icons.xxx)`；否则用自定义 `p.Glyph`。
- 静态门禁：迁移完成后用 grep 检查 `import 'package:flutter/material.dart';`（无 show/as）应只剩兼容桥或已删除。

### 2.2 全局组件映射表

| 现有 | Prism 目标 | 关键备注 | 波次 |
| --- | --- | --- | --- |
| `MaterialApp` | `p.PrismApp` | 补 `ViewScope`/`UiLocalizations`；`debugShowCheckedModeBanner: false` | W2 |
| `Scaffold` | `p.PrismScaffold(bar: ..., body: ...)` | `bar` 必填；每页一个，外壳不再套 Material Scaffold | W5/W6 |
| `AppBar` / `BackButton` / `SliverAppBar` | `p.AppBar` + 共享 `p.ScaffoldBar` 工厂 | `p.AppBar` 不是 `PreferredSizeWidget`；`SliverAppBar` 见 2.3 | W4–W6 |
| `ListTile` | `p.ListRow`（外套 `p.Card`/`p.Surface`） | `title/subtitle/trailing` 均为 Widget，可保留多行 | W5/W6 |
| `Material + InkWell` 卡片 | `p.Card(onPressed: ..., child: ...)` | 自带按压高光/焦点/语义；移除 `InkWell` | W4/W5 |
| `TextField` / `InputDecoration` | `p.TextField` / `p.SearchField` / `p.InputDialog` | 搜索页直接替换（`focusNode`/`autofocus`/`onSubmitted` 齐备） | W4/W5 |
| `FilterChip`/`ChoiceChip`/`ActionChip` | `p.Chip(label, selected, onPressed, opensMenu)` | `onSelected(bool)` → `onPressed` 内自行翻转；分类徽章用 `p.TonalChip` | W5 |
| `InputChip(onDeleted)` | `p.Chip(label, onDeleted: ...)` | 搜索历史 chip 直接对应 | W5 |
| `Switch`/`Checkbox`/`Slider` | 同名 prism 组件 | 前缀隔离；`CheckboxListTile` → `p.Checkbox` + `p.ListRow` | W5/W6 |
| `FilledButton`/`OutlinedButton`/`TextButton`/`IconButton` | 同名 prism 组件；bar 内用 `p.TonalButton`/`p.AppBarActionButton` | 注意同名 import | W5/W6 |
| `AlertDialog` + `showDialog<T>` | `p.AlertDialog` + `p.showFloatingDialog<T>` | `actions` 内 `Navigator.pop(value)`；危险操作 `destructive: true` | W5/W6 |
| `showModalBottomSheet<T>` | `p.showSheet<T>` / `p.showFormSheet<T>` / `p.showSnapSheet<T>` | 桌面自动转 side/form sheet；`Navigator.pop(value)` 保留 | W5/W6 |
| `SimpleDialog`/`RadioListTile` | `p.PopupMenu` + `p.ListRow`/`p.Card`，或 `p.AlertDialog` + 自定义单选行 | 设置页统一收口到共享 `SettingsPicker` | W5 |
| `SnackBar`/`ScaffoldMessenger` | `p.BannerHost.maybeOf(context)?.show(text, level: ...)` | 无 `hideCurrent`；映射 info/success/warning/error | W5/W6 |
| `CircularProgressIndicator` | `p.ActivityIndicator`（整页用 `.page`） | 保留 `semanticLabel` | W5/W6 |
| `LinearProgressIndicator` | 同名 prism 组件 | `value: null` 为不确定进度 | W5 |
| `ExpansionTile` | `p.SliverCollapsibleSection`/`CollapsibleHeader` 或保留（见 2.3） | 无独立非 sliver 版本；按页决策 | W5 |
| `MaterialPageRoute` | `p.CardPageRoute` / `p.FadePageRoute` | `PrismApp` 默认即 `CardPageRoute` | W5/W6 |
| `Divider` | `p.Divider` | 无主题槽位 | W5/W6 |
| `Icon(Icons.*)` | `p.GlyphIcon(p.Glyphs.*)` 或自定义 `p.Glyph`；bar 动作可用 `p.AppBarActionButton(icon:)` | 内置 `Glyphs` 仅约 20 个，无 home/grid/public/star/storage | W3 |
| `Theme.of(context).colorScheme` | `context.colorScheme` / `p.Theme.of(context).colorScheme` | 类型变 prism | 全程 |
| `Scaffold.backgroundColor` | `p.Surface(color: ...)` / `p.PrismScaffold.backgroundColor` | 用 `SurfaceLevel` 取色 | W5/W6 |

### 2.3 Material-only 与无直接对应物的处理决策

| 能力 | 涉及文件 | 一期决策 | 备选/债务 |
| --- | --- | --- | --- |
| `RefreshIndicator` | `pages/tieba/forum_page.dart` | 新增共享 `lib/widgets/prism_refresh.dart`：`NotificationListener<ScrollNotification>` + overscroll 阈值 + `p.ActivityIndicator`（prism 无下拉刷新组件） | 未就绪前在兼容桥内保留 Material `RefreshIndicator`；必须保留下拉刷新行为 |
| `SliverAppBar(floating/snap/pinned)` | `reader_page.dart`、`thread_page.dart` | **保留 `NestedScrollView` + Material `SliverAppBar` 在桥内**，只替换 header/action card | 二期可改 `p.PrismScaffold` 固定 bar，接受滚动行为变化；记为债务 |
| `ExpansionTile` | `glossary_page.dart`、`settings_page.dart` | glossary 改 `p.SliverCollapsibleSection`（结构直白）；settings 一期保留在桥内（平台通道密集，sliver 化风险高） | settings 债务登记；不得因此让整页停留在 Material Scaffold |
| `SelectableText.rich` + `WidgetSpan` 表情 | `widgets/tieba_rich_text.dart`、`thread_page.dart` | **W4 先 spike**：表情是否渲染/可选中/可复制；通过则换 prism `SelectableText.rich` | 不通过则把该共享 widget 单独留在桥内，隔离影响面 |
| `WebViewWidget` / cookie 轮询 | `tieba_login_page.dart` | 原样保留，仅换标题栏与说明文本 | — |
| `PageView`/`InteractiveViewer`/`Image` | `photo_viewer.dart` | Flutter widgets 原样保留；`Scaffold(black)` → `p.Surface(color: Color(0xFF000000))` | — |
| `Dismissible` | `collection_page.dart` | 原样保留；`confirmDismiss` 改 `p.showFloatingDialog<bool>` | — |
| `ScaffoldMessenger` | 所有迁移页 | 改 `BannerHost`；未迁移页由兼容桥兜底 | W7 桥删除后不得残留 |

---

## 3. 导航与 dock 取舍

### 3.1 前提再确认

「neo-brutalist / 无阴影 / 无模糊」不适用于本次目标包。`prism_ui` 自带 `LiquidGlass`、`LiquidGlassScope`、`SurfaceLevel.floatingOf`、`NavigationDock` 的 lens 动画——**它的设计语言就是浮动玻璃**。因此取舍不是「去玻璃 vs 保玻璃」，而是「保留 Bettbox 自绘 dock 的行为细节 vs 换成 prism 官方 dock 的视觉与交互」。

现状（`lib/app.dart:53-147`、`lib/widgets/app_dock.dart`）：`Scaffold + Stack + Positioned` 悬浮，`CustomPainter + BoxShadow` 画胶囊，`VelocityTracker` 拖拽选择，`AnimatedSlide` 滚动隐藏，`AppScope.haptic` 控制 `HapticFeedback.selectionClick()`（app_dock.dart:74-75）。

### 3.2 方案矩阵

| 方案 | 实现 | 视觉一致性 | 5 个图标 | 滚动隐藏 | 触感开关 | 代码量/风险 |
| --- | --- | --- | --- | --- | --- | --- |
| **A（选定）** | `p.NavigationDock` + 5 个自定义 `p.Glyph` + 外壳 `AnimatedSlide`/`IgnorePointer` 包装 | 高：官方 iOS 玻璃 dock，替换自绘阴影 | 需美术 5 个 24dp 笔画图标（一次性） | 保留（外壳包装，dock 无 hidden 参数） | **prism 内部无条件反馈**，开关对导航失效（见 3.4） | 中：341 行自绘可删除；新增约 1 个共享文件 |
| B | `p.NavigationBar`（固定底栏，`icon` 是 Widget） | 中：变固定栏，失去悬浮/透镜 | 可直接 `Icon(Icons.*)`，零美术成本 | 无意义（固定栏） | 同样受 `PressRegion` 无条件反馈影响 | 低：最快、最稳；视觉降级明显 |
| C | 保留 `AppDock`，仅换色板 | 低：仍是旧压印阴影/自绘，非 prism 体系 | 原样 | 原样 | 原样可用 | 低风险但不符合「全面替换」，只作为回退 |

### 3.3 选定方案 A 的边界

- 新增 `lib/widgets/prism_dock.dart`：集中定义 5 个 `p.Glyph`（24×24 画布、`strokeWidth 1.8`，用 `p.GlyphPolyline`/`GlyphBox`/`GlyphArc` 等构造；可参考 `prism_ui/lib/icons/glyphs.dart` 的写法），标签维持 `['首页','书库','网络','收藏','数据']`。
- `p.NavigationDock({destinations, selectedIndex, onSelected})` 只接受 `p.NavigationDockDestination(glyph, label)`；点击回调用来更新 `AppScope.tabIndex` 并把 `dockHidden` 置 false（保持现有首页快捷入口逻辑）。
- **全局 dock 不放入 `p.PrismScaffold.foot`**：`HomeShell` 用 `IndexedStack` 保活 5 个页面，dock 必须只有一份；继续用外壳 `Stack + Positioned` 叠加，页面底部留白由共享 `DockInset` 使用 `p.NavigationDock.insetOf(context)` 计算，删除现有硬编码 `bottom: 96/140`。
- `PrismApp.liquidGlass` 需显式设置（如 `LiquidGlassQuality.standard`），否则默认「draws no glass」，dock 会失去玻璃观感。
- 外壳层级：`p.Surface(page) → IndexedStack(pages，各自 p.PrismScaffold) → AnimatedSlide(IgnorePointer(p.NavigationDock)) → p.ViewScope` 由 `PrismApp.builder` 提供。注意 `ViewScope` 必须在 dock 之上。

### 3.4 触感行为（必须记录的已知变化）

- 证据：`navigation_dock.dart:1465,1490` 无条件 `HapticFeedback.selectionClick()`；`press_region.dart:97`、`press_surface.dart:272` 无条件 `Feedback.forTap(context)`。
- 结论：迁移后 `AppScope.haptic`（设置页「点击震动」）**无法关闭 prism 组件自带反馈**；它只能继续控制应用自己显式调用的 `HapticFeedback`。
- 决策：一期接受该变化并在发布说明中列为已知差异；若用户要求恢复，按优先级选择：① 仅针对 dock vendor/patch 一个带 `hapticEnabled` 参数的副本（固定 commit、保留 GPL/NOTICE）；② 全量切到方案 B；③ 放弃 prism 按压组件（不推荐）。此为开放项 O2（第 8 节）。
- 验收：实机验证 dock 拖拽/点击、`dockHidden` 隐藏/回显、切页复位、`NavigationDock.insetOf` 与内容不重叠。

---

## 4. 共享组件边界

**依赖方向（单向，禁止反向）**：`pages/*` → `widgets/*` → `theme.dart` + `l10n/*` → `prism_ui`/Flutter。`theme.dart` 与 `l10n/` 不得 import 任何页面或业务服务；`widgets/` 不得 import 数据库/网络层。

| 文件 | 状态 | 职责（只做这些） |
| --- | --- | --- |
| `lib/theme.dart` | 修改 | `AppThemeOption`/`appThemes` 数据不变；新增 `themeStyleOf`、`buildPrismTheme`；临时保留 `buildTheme` 给兼容桥 |
| `lib/l10n/prism_ui_zh.dart` | 新增 | `UiLocalizations` 20 个中文字符串 + `LocalizationsDelegate`；无业务逻辑 |
| `lib/widgets/legacy_material_bridge.dart` | 新增，**W7 删除** | 仅提供 material `Theme`/`ScaffoldMessenger`/`DefaultTextStyle`/本地化代理 |
| `lib/widgets/prism_app_bar.dart` | 新增 | 唯一构造 `p.ScaffoldBar(isCompact: p.isCompactBar(context, context.isMobileView), listenable: Listenable.merge(const []), loading: ...)` + `p.AppBar` 的工厂；13 个页面共用，避免参数漂移 |
| `lib/widgets/prism_dock.dart` | 新增（替代 `app_dock.dart`） | 5 个自定义 Glyph、标签、滚动隐藏包装、`p.NavigationDock.insetOf` 辅助；与 `AppScope` 的**唯一**集成点 |
| `lib/widgets/prism_refresh.dart` | 新增（条件） | 通用下拉刷新容器：`ScrollNotification` + `p.ActivityIndicator`；仅 forum 页使用，可单独回滚 |
| `lib/widgets/category_style.dart` | 修改 | 纯数据层；只把亮度来源换成 `context.colorScheme.brightness`；分类色保留给 `p.TonalChip` |
| `lib/widgets/document_card.dart` | 修改 | 叶子组件：`p.Card(onPressed)` + `p.TonalChip` + `AppTextStyle`；保留 2 行标题/4 行预览截断 |
| `lib/widgets/tieba_rich_text.dart` | 修改（带 spike） | 58 个表情映射与 `WidgetSpan` 的**唯一**容身处；决定 prism 或桥内 Material 实现 |
| `lib/app.dart` | 修改 | `AppScope` 数据契约不动；`HomeShell` 改 `p.Surface + IndexedStack + dock overlay`；不再 import material Scaffold |
| `lib/widgets/app_dock.dart` | 保留至 W7 | W3 后成为无引用文件但**不立即删除**，作为 L2 回退保险；W7 统一清理 |

---

## 5. 逐文件迁移顺序

### 5.1 波次总表

每波一个提交/PR，退出条件不满足不得进入下一波；波次间不允许跨波顺手修改。

| 波次 | 范围 | 涉及文件 | 退出条件 |
| --- | --- | --- | --- |
| **W0** | 基线与依赖 | `pubspec.yaml`、`android/app/build.gradle.kts`、`android/settings.gradle.kts`、`docs/` | 打 tag `pre-prism`；`flutter pub get`/`flutter analyze` 通过；Android 构建工具链确认（见 7.1） |
| **W1** | 主题/本地化基础设施（不改页面） | `lib/theme.dart`、`lib/l10n/prism_ui_zh.dart`(新)、`lib/widgets/legacy_material_bridge.dart`(新)、`pubspec.yaml`(临时加 `flutter_localizations`) | 20 个主题组合可生成；delegate 单测通过；现有 UI 完全未变 |
| **W2** | 应用根切换 | `lib/main.dart`、`lib/app.dart`（仅包兼容桥） | app 正常启动；5 tab、主题切换、SnackBar 仍可用（此时页面仍是 Material UI） |
| **W3** | 全局导航壳 | `lib/widgets/prism_dock.dart`(新)、`lib/app.dart`、5 个 Glyph 资源定义 | dock 视觉/拖拽/滚动隐藏/切页复位通过；底部留白无双份；触感决策记录 |
| **W4** | 共享叶子组件 + spikes | `widgets/category_style.dart`、`document_card.dart`、`tieba_rich_text.dart`、`prism_app_bar.dart`、`prism_refresh.dart` | 两个 spike 有书面结论；卡片/富文本在隔离路由渲染正常 |
| **W5** | 主页面组 | `home_page.dart` → `books_page.dart` → `collection_page.dart` → `glossary_page.dart` → `search_page.dart` → `browse_page.dart` → `settings_page.dart` | 每页独立退出：该页生命周期/数据来源/滚动/分页/弹层/提示行为与迁移前一致，且该页不再依赖兼容桥（保留项除外） |
| **W6** | 贴吧页面组 | `tieba_login_page.dart` → `tieba/user_page.dart` → `tieba/photo_viewer.dart` → `tieba/forum_page.dart` → `tieba/thread_page.dart` → `reader_page.dart` | 登录/切吧缓存/下拉刷新/分页/楼中楼/图片查看/表情复制全部通过 |
| **W7** | 清理与发布准备 | 删 `legacy_material_bridge.dart`、`app_dock.dart`、旧 `buildTheme`；`pubspec.yaml`；根 `LICENSE`/`NOTICE`；发布说明 | 无无谓 material import；`flutter analyze`/测试/构建通过；合规材料齐备（不发布） |

### 5.2 逐文件明细（UI 相关 20 文件 + 配置）

| 文件 | 主要改动 | 依赖前置 | 风险/注意 |
| --- | --- | --- | --- |
| `pubspec.yaml` | `sdk: ^3.13.0` + `flutter: '>=3.47.0'`；加 `prism_ui: ^0.1.3`；W1 临时加 `flutter_localizations`；W7 视情况移除 | W0 | R1：当前 `sdk: ^3.0.0` 不满足包约束；本机 Flutter 3.47.8/Dart 3.13.7 满足 |
| `lib/theme.dart` | 见 1.1/1.2 | W1 | 旧 `theme_id` 值不变；勿删 `AppThemeOption.seed`（设置页主题圆点用） |
| `lib/main.dart` | `MaterialApp` → `p.PrismApp`；`builder` 加 `ViewScope`；注册 l10n delegate；`liquidGlass` | W1 | `AppScope` 位置保持在 `PrismApp` 之上（壳内需要） |
| `lib/app.dart` | `HomeShell` 去 Material `Scaffold`，改 `p.Surface + IndexedStack + AnimatedSlide(dock)`；`scheme` 来源切换 | W2/W3 | 保住 5 页 State；`MediaQuery.removePadding(left/right)` 行为保留 |
| `lib/widgets/app_dock.dart` → `prism_dock.dart` | 删除自绘 painter，改 `p.NavigationDock`；5 个 Glyph；保留外壳滚动隐藏 | W2 | 触感差异；`NavigationDock.insetOf` 替代手算 padding |
| `lib/widgets/category_style.dart` | `Theme.of(context).brightness` → prism 亮度；颜色数据保留 | W1 | 低风险 |
| `lib/widgets/document_card.dart` | `Material+InkWell` → `p.Card`；分类徽章 → `p.TonalChip` | W4 | 2/4 行截断、点击跳转不变 |
| `lib/widgets/tieba_rich_text.dart` | `SelectableText.rich` spike 后再改；保留 58 表情 `WidgetSpan` | W4 spike | 若失败，整文件作为桥内孤岛并登记债务 |
| `lib/pages/home_page.dart` | `Scaffold/SafeArea` → `PrismScaffold + ScaffoldBar`；搜索入口用 `p.Card(onPressed)` + `GlyphIcon(Glyphs.search)`；分类贴纸 `TonalChip` | W4 | 首页快捷入口依赖 `AppScope.browseJump`，不可改契约 |
| `lib/pages/books_page.dart` | 自研 `_SegmentedControl` → `p.SegmentedControl<String>`；保 `AnimatedSwitcher`/滚动隐藏/`NotificationListener` | W4 | 顶部 inset 与 dock 隐藏联动 |
| `lib/pages/browse_page.dart` | 四种 Chip → `p.Chip`；`showModalBottomSheet` → `p.showSheet`；`ListTile` → `p.ListRow`；筛选互斥/重置/月份十二宫格保留 | W4/W5 | 滚动恢复与分页 `ScrollController` 不动 |
| `lib/pages/collection_page.dart` | 简记弹窗 → `p.InputDialog`/`p.AlertDialog`；`Dismissible` 保留；confirm → `showFloatingDialog<bool>` | W4 | 滑动删除确认返回值必须原样 |
| `lib/pages/glossary_page.dart` | `ExpansionTile` → `p.SliverCollapsibleSection`；`TextField` → `p.SearchField` | W4 | `assets/glossary_terms.json` 加载与索引不动 |
| `lib/pages/search_page.dart` | `SearchField` 完整替换；三种搜索模式/历史 chip/分页保留；结果行走 `p.ListRow` + `DocumentCard` | W4 | `autofocus`/`TextInputAction.search` 行为实机验证 |
| `lib/pages/settings_page.dart` | 最大文件：`Switch`/对话框/单选/进度/Banner 全部换；平台通道逻辑不动；`ExpansionTile` 一期留桥 | W4/W5 | 严禁顺手重构备份/WebDAV/更新/图标切换；`Theme.copyWith(dividerColor)` 删除 |
| `lib/pages/tieba_login_page.dart` | 仅标题栏/提示文本；`WebViewWidget` 保留 | W4 | cookie 轮询不动 |
| `lib/pages/tieba/user_page.dart` | `PrismScaffold` + `p.ListRow`/`p.Card`；头像 fallback 保留 | W4/W6 | 低风险 |
| `lib/pages/tieba/photo_viewer.dart` | `Scaffold(black)` → `p.Surface`；`PageView`/`InteractiveViewer` 保留 | W4/W6 | 全屏手势与关闭按钮位置 |
| `lib/pages/tieba/forum_page.dart` | 下拉刷新 → `prism_refresh`；切吧 chip→`p.Chip`；弹层→`showSheet`；提示→Banner | W4/W6 | R9：刷新手感与缓存必须保留 |
| `lib/pages/tieba/thread_page.dart` | 楼层 card/按钮/复选/分页弹窗替换；图片大图路由与楼中楼状态不动 | W4/W6 | 导入楼层结果 `List<Floor>` 返回值类型不变 |
| `lib/pages/reader_page.dart` | `NestedScrollView` 保留（桥内 SliverAppBar）；内容/操作卡换 prism；`SnackBar`→Banner | W4/W6 | R7：滚动行为优先于视觉统一 |

> 说明：`app.dart` 直接 import 5 个主页面、`search_page.dart` import `tieba/thread_page.dart` 等；Dart 会编译被 import 文件，因此每波必须保证**签名稳定**、逐页只换实现细节，避免一次改多页导致整体不可编译。

---

## 6. 风险与回退策略

### 6.1 风险登记（承接审计 R1–R15，并补充迁移期新风险）

| ID | 级别 | 风险 | 缓解/归属波次 |
| --- | --- | --- | --- |
| R1 | Blocker | SDK 约束不满足 | W0 提升 `sdk`/`flutter` 约束后先 `flutter pub get` |
| R2 | Blocker | 同名 API 冲突 | 2.1 前缀策略 + W7 grep 门禁 |
| R3 | High | `PrismApp` 非 MaterialApp | W1/W2 兼容桥；逐步移除，W7 清零 |
| R4 | High | 缺 `ViewScope`/`UiLocalizations` assert | 1.4 三件套，W2 加 smoke test |
| R5 | High | dock 只收 `Glyph` | W3 自定义 5 Glyph；备选方案 B |
| R6 | Med-High | prism 组件无条件触感 | 3.4 决策 + 开放项 O2 |
| R7 | Med-High | `SliverAppBar` 无对应 | 桥内保留，债务登记 |
| R8 | Medium | `ExpansionTile` 无独立组件 | glossary 改 sliver；settings 留桥 |
| R9 | Medium | 无下拉刷新 | `prism_refresh` 共享组件，独立可回滚 |
| R10 | Medium | `WidgetSpan` 表情选择行为 | W4 spike，失败则隔离在桥内 |
| R11 | Medium | 双重 top/bottom inset | W3 统一 `NavigationDock.insetOf` + `context.bottomInset`；逐页截图验收 |
| R12 | Medium | 主题 ColorStyle 需设计确认 | 一期全 `soft`；二期按 1.1 表微调 |
| R13 | High→**已接受** | GPL-3.0 合规 | D0/D1：补 LICENSE/NOTICE、源码义务说明；t7 不发布 |
| R14 | Low-Med | 字号阶梯差异 | 1.3 映射表 + 例外清单 |
| R15 | Low | pub 0.1.3 与 GitHub main 不一致 | 锁 `^0.1.3`；若 vendor 补丁固定 commit |
| **R16** | High | **兼容桥长期滞留**，形成「换了壳但仍是 Material」的半迁移状态 | 每页退出条件显式要求移除该页桥依赖；W7 删除文件；captain 按波次验收 |
| **R17** | Medium | **Android 工具链**：AGP 8.9.1 + `JavaVersion.VERSION_11`（`android/app/build.gradle.kts`）可能与 Flutter 3.47 要求的 JDK 17 冲突 | W0 实机 `flutter build apk --debug` 验证；必要时升 `compileOptions`/`jvmTarget` 到 17 并同步 CI |
| **R18** | Medium | **图标资源差异**：iOS Glyph 与现有 Material outlined 图标语义不完全一一对应 | W3 出 5 个 24dp 笔画图标并做手机尺寸评审；不通过则切方案 B |
| **R19** | Low | 遗留 `uses-material-design: true` / `Icons.*` 清理遗漏 | W7 grep 门禁；若保留方案 B 则显式记录例外 |

### 6.2 回退层级

- **L0 单文件回退**：每页改动独立提交；出现行为回归先 `git revert` 该页提交，其它页不受影响（页面间仅通过 `AppScope` 契约耦合）。
- **L1 波次回退**：W0 打 `pre-prism` tag；每波一个 PR，回退整个 PR 即可。`app_dock.dart` 保留到 W7，W3 失败可直接切回方案 C。
- **L2 混合回退**：导航壳出问题时，把 `prism_dock.dart` 的 `dockMode` 常量临时切到旧 `AppDock`（文件保留期内）；主题/页面层仍保持已迁移成果。
- **L3 全局回退**：`git revert W2..W7` 或基于 `pre-prism` 重建；**无需数据迁移**——`theme_id`/`haptic_enabled` 等键与取值均未改变，用户设置与 DB 原样可用。
- 禁止：在兼容桥中新增业务逻辑；以「暂时先用 Material」为由跳过页面退出条件；未记录债务就进入下一波。

---

## 7. 验证与发布准备

### 7.1 命令级门禁（每波结束执行）

```bash
cd E:/hu/work/app/flutter
flutter pub get
flutter analyze                       # 无新增 error；warning 需登记
flutter test                          # 新增主题/l10n/dock 单测
flutter build apk --debug             # W0/W2/W3 至少各一次；W7 跑 --release
```

- W7 grep 门禁：迁移后的 `lib/**/*.dart` 不得出现无 `show`/`as` 限制的 `package:flutter/material.dart` import；允许清单必须写进发布说明。
- 若 macOS 可用，补 `flutter build ios --no-codesign`；Windows 环境下如无法验证 iOS，明确标注未验证，不声称通过。

### 7.2 人工验收清单（按波次）

1. W2：冷启动、5 tab 切换、系统深浅色切换、主题 10 项切换、`theme_id` 重启后保留、遗留 SnackBar 可见。
2. W3：dock 拖拽选页、滚动隐藏/上滑回显、切页复位、首页快捷入口跨页跳转、`insetOf` 不与内容重叠、玻璃效果在真机可见。
3. W4：卡片点击、分类贴纸、表情 `#(x)` 渲染与复制正文、文章卡片两行标题/四行预览截断。
4. W5：书库分页与滚动恢复；来源/月份/日期筛选互斥与重置；搜索自动聚焦/三模式/加载更多/历史 chip；简记新建/编辑/滑动删除确认；WebDAV 配置、备份/恢复、更新检查与镜像选择；名词解释展开；设置项开关与对话框返回值。
5. W6：贴吧登录与 cookie；切吧缓存；下拉刷新；楼层分页/楼中楼/导入确认与结果返回；图片查看器左右滑、缩放、关闭；阅读页滚动与操作按钮。
6. 全量：Banner 与 dock 不重叠；顶栏/底部无双重留白；暗色下 10 套主题均无低对比文本；系统返回键/手势返回行为一致。
7. 触感：导航与点击反馈实际行为与 D3/O2 记录一致。

### 7.3 GPL-3.0 合规交付（D0/D1；不发布）

- 仓库根新增 `LICENSE`（GPL-3.0 全文）与 `NOTICE`（声明使用 `chen08209/prism_ui`，保留其 NOTICE 中的适配代码归属）。
- 发布说明写明：依赖来源与版本（`prism_ui ^0.1.3`）、许可证、对应源码获取/提供方式、若 vendor 补丁则固定 commit 与补丁说明。
- t7 只生成发布物与清单；**不执行上传/发布**，是否发布由用户决定。

---

## 8. 待确认事项（开放项）

| ID | 事项 | 影响 | 默认推进方式 |
| --- | --- | --- | --- |
| O1 | 5 个 dock 图标的视觉稿（首页/书库/网络/收藏/数据） | W3；不通过则改方案 B | 按 `Glyph` 24dp 笔画自行绘制，W3 手机尺寸评审 |
| O2 | 设置页「点击震动」在 prism 组件上是否必须继续生效 | W3/W7 与发布说明 | 一期接受 prism 自带反馈；若否决则按 3.4 顺序处理 |
| O3 | 二期是否对 `ocean/tieba_blue/tieba_red/tieba_pink/tieba_black` 调整 `ColorStyle` | 仅视觉，不影响架构 | 一期统一 `soft`；上线前做 10×2 截图对比再定 |

---

## 附录：证据索引

- 审计报告：`E:\hu\work\app\flutter\docs\prism_ui_audit.md`（逐文件映射表 §3、风险 R1–R15、验证清单 §6.2）。
- 应用侧证据：`lib/theme.dart:11-24`（10 套种子）、`lib/main.dart:94-101`（MaterialApp）、`lib/app.dart:53-147`（dock overlay）、`lib/widgets/app_dock.dart:74-75,202-207`（触感与自绘阴影）。
- prism 侧证据（本地快照 `E:\dsh\.tmp\prism_ui/lib`）：`README.md:1-80`（定位、quick start、ColorStyle）；`prism_ui.dart`（导出）；`app.dart:28-86,120-160`（PrismApp、BannerHost）；`theme_data.dart:110-160,233-250`（ThemeData/Theme）；`color_scheme.dart:8-16`、`color.dart:12-23`（fromSeed/ColorStyle）；`surface.dart:10-35`（SurfaceLevel）；`scaffold.dart:44-96,215-245,594-640`（PrismScaffold/ScaffoldBar/AppBar）；`navigation_dock.dart:512-560,1465,1490`（dock API/触感）；`navigation_bar.dart:8-30`（Widget icon）；`icons/glyph.dart:8-16`、`icons/glyphs.dart`（自定义 Glyph）；`l10n.dart:5-30`（20 个 getter）；`view_scope.dart:21-39`；`context.dart`（`colorScheme`/`bottomInset`/`isMobileView`）；`dialog.dart:44-60,400-420`、`sheet.dart:93-120`、`banner.dart:90-157`、`collapsible_section.dart:21-52`、`card.dart:108-140`、`list_row.dart:16-40`、`chip.dart:23-110`、`search_field.dart:40-58`、`segmented_control.dart:63-80`、`selectable_text.dart:38-60`。
- 版本/许可：`prism_ui` pub `^0.1.3`，GitHub `chen08209/prism_ui` LICENSE = GPL-3.0（captain 已独立核实）；用户已明确接受。
