# 扫书新典 Flutter UI → FlClash `prism_ui` 审计报告

- 审计时间：2026-12-11（Asia/Hong_Kong）
- 审计对象：`E:\hu\work\app\flutter`
- **审计对象澄清**：经确认，目标是 **FlClash 的 `prism_ui`**（`chen08209/prism_ui`），不是 pub.dev 上的 `prism_ui_kit`（neo-brutalist 暗色组件库）。两者 API、主题和组件完全不同，本报告只针对前者。
- 审计范围：`lib/app.dart`、`lib/main.dart`、`lib/theme.dart`、`lib/pages/**/*.dart`、`lib/widgets/*.dart`、`pubspec.yaml`；仅只读核对，未修改任何 Dart 文件。
- 交付物：本文 `docs/prism_ui_audit.md`（唯一新增文件）。

**结论摘要**

1. `prism_ui` 是**完整应用壳 + 组件体系**：`PrismApp`（`WidgetsApp`）、`PrismScaffold`、`AppBar`、`NavigationDock`、`NavigationSidebar`、`Card`、`ListRow`、`TextField`、`AlertDialog`、`showSheet` 等一应俱全，能够覆盖当前 Material 骨架。
2. 它**不基于 Material/Cupertino**，自带 `ThemeData`、`ColorScheme`、`Theme`、`Switch`、`Checkbox`、`TextField` 等同名 API；接入时必须用 `hide` 或前缀隔离，不能和 `package:flutter/material.dart` 直接混用。
3. 必须同时接入 `PrismApp`、`ViewScope`、`UiLocalizations` 三件套；缺 `ViewScope`/`UiLocalizations` 会在运行时 assert。
4. 当前应用是 Material 3 + 10 套 `ColorScheme.fromSeed` 主题，迁移后应改为 `prism_ui.ColorScheme.fromSeed(seedColor, brightness, style)`，10 套种子色可以保留。
5. 主要阻塞：**Dart SDK 约束**、**Material 与 prism_ui 同名 API/局部 Material-only 组件**、**5 个 tab 图标要改成 `Glyph`**、**GPL-3.0 许可证**、**RefreshIndicator/ScaffoldMessenger 等 Material 专属能力**。

---

## 1. `prism_ui` 核实结果

### 1.1 版本与依赖约束

| 项目 | 核实结果 | 证据 |
| --- | --- | --- |
| 当前稳定版 | `0.1.3`，发布于 `2026-11-19T08:52:48Z` | [pub.dev API](https://pub.dev/api/packages/prism_ui) |
| 仓库 | `https://github.com/chen08209/prism_ui` | [GitHub](https://github.com/chen08209/prism_ui) |
| 许可证 | **GPL-3.0**；`NOTICE` 还列出 Apache-2.0/MIT/BSD-3-Clause 的适配代码 | [LICENSE](https://github.com/chen08209/prism_ui/blob/main/LICENSE)、[NOTICE](https://github.com/chen08209/prism_ui/blob/main/NOTICE) |
| 环境约束 | `sdk: >=3.10.0 <4.0.0`，`flutter: >=3.47.0` | [pubspec.yaml](https://github.com/chen08209/prism_ui/blob/main/pubspec.yaml) |
| 依赖 | `flutter`、`collection ^1.19.1`、`freezed_annotation ^3.1.0`、`path_parsing ^1.1.0`；无 Material/Cupertino 依赖 | 同上 |
| 本机工具链 | Flutter `3.47.8 stable` / Dart `3.13.7`，满足包要求 | `flutter --version` |
| 应用现状 | `pubspec.yaml:7` 为 `sdk: ^3.0.0`，低于 `>=3.10.0` | `pubspec.yaml:6-7` |
| 仓库 main 分支 | 审计时 `d0cc183`（2026-12-11），包含 0.1.3 之后的未发布修复；建议依赖 pub 的 `^0.1.3`，若走 path/submodule 则固定 commit | `git log -1` |

> **阻塞项 R1**：应用 `environment.sdk` 必须提升到至少 `>=3.10.0 <4.0.0`（建议 `^3.13.0`），并补 `flutter: '>=3.47.0'` 约束；否则 `flutter pub get` 失败。

### 1.2 组件清单

`prism_ui` 的 `lib/prism_ui.dart` 导出 100+ 个文件/类；按迁移用途分组：

| 分组 | 组件 |
| --- | --- |
| 应用壳 | `PrismApp`、`PrismScaffold`、`ScaffoldBar`、`AppBar`、`AppBarClearance`、`NavigationDock`/`NavigationDockDestination`、`NavigationBar`/`NavigationDestination`、`NavigationSidebar`/`SidebarDestination`、`Surface`/`SurfaceScope`/`SurfaceLevel` |
| 覆盖层 | `showFloatingDialog<T>`、`AlertDialog`、`AlertActions`、`showSheet<T>`、`showFormSheet<T>`、`showExtend<T>`、`showSnapSheet<T>`、`SnapSheetRoute`、`PagedSheet`、`SideSheet`、`SheetHeader`、`PopupAnchor`/`PopupMenu`/`PopupMenuItem`、`ContextMenuRegion`、`BannerHost`/`BannerHostState`、`Tooltip` |
| 控件 | `FilledButton`/`OutlinedButton`/`TextButton`/`IconButton`、`TonalButton`/`TonalButtonGroup`/`TonalButtonTheme`、`ConnectedButton`/`ConnectedButtonGroup`、`Switch`、`Checkbox`、`Slider`、`SegmentedControl<T>`、`SizedSegmentedControl`、`Chip`/`TonalChip`/`MetaChip`、`TextField`/`InputDecoration`、`SearchField`、`SecretTextFormField`、`InputDialog`、`Form`、`FormSheetRoute` |
| 列表 | `ListRow`、`ListHeader`/`ListFooter`、`PrismListView`/`SliverPrismList`、`SliverCollapsibleSection`/`SliverCollapsibleGroups`/`CollapsibleHeader`、`PrismReorderableListView`、`ListTextScope`、`SelectionMark` |
| 效果 | `LiquidGlass`/`LiquidGlassScope`/`LiquidGlassStyle`、`PressSurface`/`PressRegion`/`PressLook`/`ElasticPress`、`ActivityIndicator`/`LoadingBar`、`LinearProgressIndicator`、`SkeletonText`/`SkeletonPill`、`NullStatus`/`NullStatusSwitcher`/`EmptyIllustration`、`PageTransitionSwitcher`/`FadeThroughTransition`/`OpenContainer`、`Scrollbar`/`FloatingScrollbar` |
| 基础 | `ThemeData`/`Theme`/`ThemeMode`、`ColorScheme`/`ColorStyle`/`seededColorScheme`、`AppTextStyle`、`AppCorner`/`AppRadius`/`AppShape`、`Glyph`/`GlyphIcon`/`Glyphs`/`GlyphIcon`、`UiLocalizations`、`ViewScope`、`ListInsets`/metrics、`Divider`、`Skeleton` |

来源：[README](https://github.com/chen08209/prism_ui/blob/main/README.md)、[`lib/prism_ui.dart`](https://github.com/chen08209/prism_ui/blob/main/lib/prism_ui.dart)。

### 1.3 主题 API

- `PrismApp` 接受 `ThemeData? theme` / `darkTheme` / `ThemeMode themeMode`，与 MaterialApp 类似，但类型是 prism_ui 自己的 `ThemeData`。
- `ThemeData` 工厂参数：`colorScheme`、`brightness`、`platform`、`fontFamily`、`fontFamilyFallback`、`visualDensity`、`tapTargetSize`、`scaffoldBackgroundColor`、`elevatedColorScheme`（[theme_data.dart:110-146](https://github.com/chen08209/prism_ui/blob/main/lib/theme_data.dart#L110-L146)）。
- `ColorScheme.fromSeed({required Color seedColor, Brightness brightness = Brightness.light, ColorStyle style = ColorStyle.soft})`（[color_scheme.dart:8-16](https://github.com/chen08209/prism_ui/blob/main/lib/color_scheme.dart#L8-L16)）。
- `ColorStyle`：`vivid`（强调色）、`tinted`（背景染上种子色）、`soft`（柔和，默认）、`monochrome`（去色）（[color.dart:12-23](https://github.com/chen08209/prism_ui/blob/main/lib/color.dart#L12-L23)）。
- `ColorScheme` 仍提供 M3 风格角色：`primary`、`onPrimary`、`primaryContainer`、`surface`、`surfaceContainerLow/High/Highest`、`outlineVariant`、`errorContainer`、`onSurfaceVariant` 等，因此现有大量 `scheme.surfaceContainerLow` 代码可保留，但类型要换成 prism_ui 的 `ColorScheme`。
- 排版：`AppTextStyle` 是 iOS Dynamic Type 比例（`display 40/44`、`largeTitle 34/41`、`title1 28/34`、`pageTitle 24/30`、`title2 22/28`、`title3 20/25`、`headline 17/22`、`body 17/22`、`callout 16/21`、`subheadline 15/20`、`footnote 13/18`、`caption1 12/16`、`caption2 11/13`），支持 `emphasized` 与 `AppTextStyle.custom`（[typography.dart](https://github.com/chen08209/prism_ui/blob/main/lib/typography.dart)）。
- 形状：`AppCorner`（`sm 8`、`md 16`、`lg 20`、`xl 24`、`xxl 28`、`listGroup 26`、`alert 34`、`full`）、`AppRadius`、`AppShape`（连续超椭圆，含 `AppShape.full`/`input`）；现有 `BorderRadius.circular(20/26)` 应映射到 `AppShape.lg`/`AppShape.all(AppCorner.listGroup)`。
- 表面层级：`SurfaceLevel.page/card/block/inset`，`colorOf(ColorScheme)` 映射到 `surface`/`surfaceContainer*`，替代当前页面里散落的 `scheme.surfaceContainerLow` 等（[surface.dart:10-35](https://github.com/chen08209/prism_ui/blob/main/lib/surface.dart#L10-L35)）。

### 1.4 与 `MaterialApp` / `Scaffold` 的兼容约束

| 维度 | 结论 |
| --- | --- |
| 应用入口 | `PrismApp` 是 **`WidgetsApp`**，不是 `MaterialApp`；没有 `routes`/`onUnknownRoute`，但有 `home`、`onGenerateRoute`、`navigatorKey`、`builder`、`localizationsDelegates`、`supportedLocales`、`textScale`、`liquidGlass`、`emojiFont` 等（[app.dart:28-86](https://github.com/chen08209/prism_ui/blob/main/lib/app.dart#L28-L86)）。 |
| `Scaffold` | `PrismScaffold` 要求 `bar`（`PreferredSizeWidget`）和 `body`，可选 `headerBuilder`、`foot`、`footActions`、`footHidden`、`footInset`、`backgroundColor`、`resizeToAvoidBottomInset`（[scaffold.dart:50-96](https://github.com/chen08209/prism_ui/blob/main/lib/scaffold.dart#L50-L96)）。 |
| `AppBar` | `prism_ui.AppBar` **不是** `PreferredSizeWidget`；要放进 `PrismScaffold.bar` 必须用 `ScaffoldBar` 包一层（`ScaffoldBar` 实现 `PreferredSizeWidget`，并加浮动 header/loading line）。 |
| 导航 | `PrismApp` 默认 `pageRouteBuilder` 是 `CardPageRoute`；页面跳转应使用 `CardPageRoute(builder: ...)` 或 `FadePageRoute`，不再使用 `MaterialPageRoute`。 |
| `ViewScope` | 必须由 app 的 `builder` 提供：`ViewScope(size: size, isMobile: size.width < 600, child: child!)`；`context.isMobileView` 等内部会 assert（[view_scope.dart:21-39](https://github.com/chen08209/prism_ui/blob/main/lib/view_scope.dart#L21-L39)）。 |
| `UiLocalizations` | 组件自带文案（关闭、取消、搜索、清空、更多等）从 `UiLocalizations.of(context)` 读取；没有 delegate 会 assert（[l10n.dart:5-16](https://github.com/chen08209/prism_ui/blob/main/lib/l10n.dart#L5-L16)）。当前应用没有实现，必须新增。 |
| 对话框 | `showFloatingDialog<T>({context, child, dismissible})` 返回 `Future<T?>`；`AlertDialog` 的 `actions` 是任意 Widget，可直接 `Navigator.pop<T>(value)`，因此现有 `showDialog<bool/String/File/List<Floor>>` 可迁移（[dialog.dart:44-60](https://github.com/chen08209/prism_ui/blob/main/lib/dialog.dart#L44-L60)）。 |
| BottomSheet | `showSheet<T>`/`showFormSheet<T>` 返回 `Future<T?>`，移动端是 bottom sheet、桌面端是 side sheet/form sheet；`showSnapSheet<T>` 支持 detents（[sheet.dart:93-143](https://github.com/chen08209/prism_ui/blob/main/lib/sheet.dart#L93-L143)）。 |
| SnackBar | 没有 `ScaffoldMessenger`/`SnackBar`；用 `BannerHost.maybeOf(context)?.show(text, level: BannerLevel.info/success/warning/error, onTap: ...)` 替代（[banner.dart:137-157](https://github.com/chen08209/prism_ui/blob/main/lib/banner.dart#L137-L157)）。 |
| 进度 | `ActivityIndicator` 替代 `CircularProgressIndicator`；`LinearProgressIndicator(value: null)` 支持不确定进度，`value: x` 支持确定进度（[linear_progress.dart:7-22](https://github.com/chen08209/prism_ui/blob/main/lib/linear_progress.dart#L7-L22)）。 |
| 输入 | `TextField` 参数完整（controller、focusNode、decoration、textInputAction、maxLines、obscureText、onSubmitted、inputFormatters 等）；`SearchField` 也有 `focusNode`/`autofocus`/`onSubmitted`（[text_field.dart:832-938](https://github.com/chen08209/prism_ui/blob/main/lib/text_field.dart#L832-L938)、[search_field.dart:26-54](https://github.com/chen08209/prism_ui/blob/main/lib/search_field.dart#L26-L54)）。 |
| 图标 | `Glyph` 是笔画图标引擎；`Glyphs` 只有 20 个内置图标（返回、关闭、搜索、复制等），**没有** home/grid/public/star/storage。`NavigationDockDestination` 只接受 `Glyph`，不能直接塞 `IconData`。 |
| Material-only | `RefreshIndicator`、`ScaffoldMessenger`/`SnackBar`、`MaterialPageRoute`、`Material`/`InkWell` 等没有 prism_ui 对应物；`PageView`、`InteractiveViewer`、`Image`、`Dismissible`、`WebViewWidget` 属于 Flutter/第三方 widgets，可保留。 |

---

## 2. 现有应用结构

### 2.1 应用骨架

- `lib/main.dart:1-104`：`MaterialApp(theme: buildTheme(id, light), darkTheme: buildTheme(id, dark), themeMode: ThemeMode.system, home: HomeShell())`；外层 `AppScope` 提供 `prefs/favorites/themeId/changeTheme/dockHidden/haptic/tabIndex/browseJump`。
- `lib/app.dart:53-147`：`HomeShell` 用 `Scaffold + Stack + IndexedStack` 承载 5 个页面；`AppDock` 用 `Positioned(bottom: 0)` 悬浮，`AnimatedSlide` 控制滚动隐藏。
- 五个主页面各自是 `Scaffold`：`HomePage`、`BooksPage`、`TiebaForumPage`、`CollectionPage`、`SettingsPage`；详情页通过 `Navigator.push(MaterialPageRoute(...))` 打开。
- 页面切换保活依赖 `IndexedStack` 与各页 `State`；`BooksPage` 的 `AnimatedSwitcher`、`BrowseSection` 的 `ScrollController`/静态缓存、`TiebaForumPage` 的静态 `_cache` 都是行为关键。

### 2.2 主题现状

`lib/theme.dart:11-24` 定义 10 套种子主题：

| ID | 名称 | 种子色 |
| --- | --- | --- |
| `teal` | 松石绿 | `#009688` |
| `ocean` | 海盐蓝 | `#1E88E5` |
| `amber` | 琥珀棕 | `#A66A2E` |
| `rose` | 樱雾粉 | `#C75B7A` |
| `violet` | 暮云紫 | `#7E57C2` |
| `tieba_blue` | 深海蓝 | `#4477E0` |
| `tieba_pink` | 少女粉 | `#FF9A9E` |
| `tieba_red` | 新年红 | `#C51100` |
| `tieba_purple` | 星空紫 | `#512DA8` |
| `tieba_black` | 高级黑 | `#171717` |

`buildTheme()` 使用 Flutter M3 `ColorScheme.fromSeed`，并定制 `AppBarTheme`、`CardThemeData`、`InputDecorationTheme`、`FilledButtonThemeData`、`ChipThemeData`、`SnackBarThemeData`、`DividerThemeData`（`theme.dart:26-77`）。

> `prism_ui` 的 `ThemeData` 没有这些子主题槽位；组件自己决定外观。迁移后 `buildTheme` 应只负责生成 `prism_ui.ColorScheme`，其余主题定制删除或改到组件参数/`TonalButtonTheme` 等。

---

## 3. 逐文件组件映射表

行号指现有实现的关键位置。`prism_ui` 的组件名均来自 `package:prism_ui/prism_ui.dart`。

| 文件 | 当前组件/结构 | 可替换的 prism_ui 组件 | 风险与保留建议 |
| --- | --- | --- | --- |
| `lib/main.dart:94-101` | `MaterialApp`、`theme`/`darkTheme`、`themeMode: system`、`home: HomeShell` | `PrismApp` + `prism_ui.ThemeData` + `prism_ui.ColorScheme.fromSeed` | 必须改根；`PrismApp` 是 `WidgetsApp`，需补 `ViewScope`、`UiLocalizations`；`MaterialApp` 不再存在。 |
| `lib/theme.dart:26-77` | `ThemeData`、`ColorScheme.fromSeed`、`AppBarTheme`、`CardThemeData`、`InputDecorationTheme`、`FilledButtonThemeData`、`ChipThemeData`、`SnackBarThemeData`、`DividerThemeData` | `prism_ui.ThemeData(colorScheme: prism_ui.ColorScheme.fromSeed(seedColor: ..., brightness: ..., style: ...))` | 10 套种子色可保留；M3 子主题配置无对应物，需删除；`ColorStyle` 选 `soft`/`vivid` 需设计确认。 |
| `lib/app.dart:92-145` | `Scaffold`、`Stack`、`IndexedStack`、`AnimatedSlide`、`IgnorePointer`、`AppDock` | `PrismScaffold` + `NavigationDock`（`foot` 或 `bottomNavigationBar` 等价位置）；`IndexedStack` 保留 | **高**：`NavigationDock` 只接受 `Glyph`，现有 5 个 `Icons.*` 需转 Glyph 或改用固定 `NavigationBar`；`NavigationDock` 内部无条件 `HapticFeedback`，绕过 `AppScope.haptic`；`PrismScaffold.foot` 的 inset 需与 `NavigationDock.insetOf` 对齐。 |
| `lib/pages/home_page.dart:17-120, 200-365` | `Scaffold`、`SafeArea`、`ListView`、`GridView.count`、`Material + InkWell` 卡片、`Container`、`Icon`、`CircularProgressIndicator` | `PrismScaffold` + `ScaffoldBar`/`AppBar`、`Card`/`TonalChip`、`SearchField` 或可点击 `Card`、`ActivityIndicator`、`GlyphIcon` | 搜索入口是“点击条”不是输入框，建议 `Card(onPressed)` + `GlyphIcon(Glyphs.search)`，不要硬套 `SearchField`；分类贴纸色仍用 `CategoryStyle` 的 `TonalChip`；`GridView` 保留。 |
| `lib/pages/books_page.dart:63-147, 159-230` | `Scaffold`、`SafeArea`、`Column`、`AnimatedSlide`、`AnimatedSize`、`NotificationListener`、`AnimatedSwitcher`、`FadeTransition`、`SlideTransition`、自定义 `_SegmentedControl` | `PrismScaffold` + `ScaffoldBar`/`AppBar`、`SegmentedControl<String>` | 自定义分段控件可被 `SegmentedControl` 直接替换（同样有滑动 lens）；`AnimatedSwitcher`/滚动隐藏逻辑保留；注意 `PrismScaffold` body 已处理顶栏 inset，避免重复 `SafeArea`/padding。 |
| `lib/pages/browse_page.dart:384-594, 597-670` | `FilterChip`/`ChoiceChip`/`ActionChip`/`InputChip`、`IconButton`、`OutlinedButton`、`TextButton`、`ListView`、`GridView.count`、`showModalBottomSheet`、`StatefulBuilder`、`TextField`、`ListTile`、`CircularProgressIndicator` | `Chip`、`TonalChip`/`MetaChip`、`SearchField`、`showSheet<T>`/`showSnapSheet<T>`、`ListRow`、`OutlinedButton`/`TextButton`、`ActivityIndicator`、`NullStatusSwitcher` | `Chip` 支持 `selected/onDeleted/onPressed/opensMenu`，可覆盖四种 chip；`showSheet<T>` 返回 `Future<T?>`，可保留 `Navigator.pop(value)`；月份十二宫格 `GridView` 保留；滚动恢复/分页 `ScrollController` 保留。 |
| `lib/pages/collection_page.dart:64-183, 185-298` | `TextField`、`InputDecoration`、`FilledButton`、`AlertDialog`、`TextButton`、`ListView`、`Dismissible`、`Material`、`ListTile`、`DocumentCard`、`CircularProgressIndicator` | `TextField`/`InputDialog`、`FilledButton`、`showFloatingDialog<bool>` + `AlertDialog`、`ListRow`、`Card`、`ActivityIndicator` | `Dismissible` 是 Flutter widgets，可保留；`confirmDismiss` 继续用 `showFloatingDialog<bool>` 返回值；`ListRow.title/subtitle` 是 Widget，可放多行内容。 |
| `lib/pages/glossary_page.dart:95-204` | `TextField`、`ChoiceChip`、`ListView.builder`、`Material`、`Theme.copyWith(dividerColor)`、`ExpansionTile` | `SearchField`/`TextField`、`Chip`、`ListRow`、`SliverCollapsibleSection`/`CollapsibleHeader`（或 `Card` + 自定义展开） | prism_ui 没有独立 `ExpansionTile`；`SliverCollapsibleSection` 是 sliver，需要改列表结构；若不想改，可保留 Material `ExpansionTile`，但需处理 Material 主题/本地化。 |
| `lib/pages/reader_page.dart:73-268, 270-339` | `Scaffold`、`NestedScrollView`、`SliverAppBar`、`BackButton`、`IconButton`、`ListView`、`Container`、`SelectableTiebaText`、`Material + InkWell` 操作钮、`SnackBar` | `PrismScaffold` + `ScaffoldBar`/`AppBar`、`Card`、`FilledButton`/`TextButton`、`BannerHost`、`SelectableText.rich` | `PrismScaffold` 的 bar 不是 sliver，替换 `SliverAppBar` 会失去 `floating/snap/pinned`；建议保留 `NestedScrollView`，仅替换 header/action card，或接受固定浮动 bar。`SelectableTiebaText` 可改用 prism `SelectableText.rich`，但含 `WidgetSpan` 表情需验证。 |
| `lib/pages/search_page.dart:154-418` | `Scaffold`、`AppBar`、`BackButton`、`TextField` + `FocusNode`/`autofocus`/`TextInputAction.search`、`FilterChip`、`InputChip`、`Wrap`、`ListView.builder`、`Material + ListTile`、`OutlinedButton`、`DocumentCard`、`CircularProgressIndicator` | `PrismScaffold` + `ScaffoldBar`/`AppBar`、`SearchField`、`Chip`、`ListRow`、`OutlinedButton`/`TextButton`、`ActivityIndicator`、`NullStatusSwitcher` | **低-中**：prism `SearchField` 有 `focusNode`/`autofocus`/`onSubmitted`，可完整替换；`ListRow` 的 `title/subtitle` 是 Widget，可保留多行网络结果；分页逻辑保留。 |
| `lib/pages/settings_page.dart:16-42, 88-1048` | `Scaffold`、`SafeArea`、`ListView`、`Material`、`Theme.copyWith`、`ExpansionTile`、`InkWell`、`Switch`、`AlertDialog`、`SimpleDialog + RadioGroup + RadioListTile`、`FilledButton`/`TextButton`、`ListTile`、`LinearProgressIndicator`、`Image.asset`、`GestureDetector`、`Stack`、`ClipRRect`、`SnackBar` | `PrismScaffold` + `ScaffoldBar`/`AppBar`、`SliverCollapsibleSection`/`CollapsibleHeader`、`Card`/`ListRow`、`Switch`、`showFloatingDialog` + `AlertDialog`、`PopupMenu`/`InputDialog`、`FilledButton`/`TextButton`、`LinearProgressIndicator`、`BannerHost`、`Chip`/`TonalChip` | **高（最大文件）**：备份/WebDAV/更新/图标切换的平台通道逻辑必须原样保留；`ExpansionTile` 分组需改 `SliverCollapsibleSection` 或自定义；`SimpleDialog` 单选需改 `PopupMenu`/`InputDialog` 或自定义；`SnackBar` 改 `BannerHost`；`Image.asset` 图标预览无 Prism 替代。 |
| `lib/pages/tieba_login_page.dart:68-94` | `Scaffold`、`AppBar`、`BackButton`、`IconButton`、`Column`、`Text`、`WebViewWidget` | `PrismScaffold` + `ScaffoldBar`/`AppBar`、`IconButton`、`GlyphIcon` | WebView 与 cookie 轮询无替代；仅替换标题栏与说明文本；低风险。 |
| `lib/pages/tieba/forum_page.dart:343-579` | `Scaffold`、`SafeArea`、`NotificationListener`、`Stack`、`ChoiceChip`、`IconButton`、`RefreshIndicator`、`ListView.builder`、`Material + InkWell`、`TiebaAvatar`、`AlertDialog`、`SnackBar`、`showModalBottomSheet` | `PrismScaffold`、`Chip`、`IconButton`、`Card`/`ListRow`、`showFloatingDialog` + `AlertDialog`、`showSheet<T>`、`BannerHost`、`ActivityIndicator` | **中高**：`RefreshIndicator` 是 Material 专属，prism_ui 无替代；要么保留 Material 并补 Material 本地化/主题，要么自写下拉刷新。下拉刷新、切吧缓存、滚动隐藏 dock 必须保留。 |
| `lib/pages/tieba/thread_page.dart:372-638, 641-756` | `Scaffold`、`AppBar`、`BackButton`、`IconButton`、`ListView.builder` + `ScrollController`、`Material + InkWell`、`ClipRRect`、`Image.network`、`SelectableTiebaText`、`TextButton`、`OutlinedButton`、`CircularProgressIndicator`、`CheckboxListTile`、`FilledButton`、`AlertDialog`、`showModalBottomSheet` | `PrismScaffold` + `ScaffoldBar`/`AppBar`、`Card`、`FilledButton`/`TextButton`、`Checkbox` + `ListRow`、`showFloatingDialog`、`showSheet<List<Floor>>`、`BannerHost`、`ActivityIndicator` | **高**：楼层分页、楼中楼展开、图片大图路由、导入选择结果都依赖现有状态；`CheckboxListTile` 需 `Checkbox` + `ListRow` 组合；`PrismScaffold` 顶栏与 `AppBar` 的 actions 布局需重新排。 |
| `lib/pages/tieba/photo_viewer.dart:27-75` | `Scaffold(backgroundColor: black)`、`Stack`、`Positioned`、`GestureDetector`、`PageView.builder`、`InteractiveViewer`、`Image.network`、`IconButton`、`Text` | `Surface(color: Colors.black)` + `Stack` + `IconButton`/`GlyphIcon`；`PageView`/`InteractiveViewer`/`Image` 保留 | prism_ui 无图集查看器；`PageView`/`InteractiveViewer` 是 Flutter widgets，可保留；`Scaffold` 可换 `Surface` 或保留（若仍引 Material）。 |
| `lib/pages/tieba/user_page.dart:70-137` | `Scaffold`、`AppBar`、`ListView`、`Row`、`TiebaAvatar`、`Text`、`OutlinedButton.icon`、`CircularProgressIndicator` | `PrismScaffold` + `ScaffoldBar`/`AppBar`、`Card`、`ListRow`、`OutlinedButton`、`ActivityIndicator` | 低风险；`TiebaAvatar` 网络头像+首字母 fallback 可保留，或后续用 `GlyphIcon`/自定义头像替换。 |
| `lib/widgets/app_dock.dart:34-341` | `Listener`、`VelocityTracker`、`AnimationController`、`CustomPainter`、`HapticFeedback`、`Container + BoxShadow`、`Semantics`、`TweenAnimationBuilder`、`Icon` | `NavigationDock` + `NavigationDockDestination(glyph, label)` | **最高 R5**：`NavigationDock` 是官方浮动 iOS dock，具备 lens/拖拽/弹簧，但只收 `Glyph`，且内部 `HapticFeedback.selectionClick()` 无法按 `AppScope.haptic` 关闭；需把 5 个 `Icons.*` 转成自定义 `Glyph` 或改用固定 `NavigationBar`（接受 Widget icon）。 |
| `lib/widgets/category_style.dart:1-59` | `CategoryStyle`、`Color`、`IconData`、`CategoryHeaderColors`、`Theme.of(context).brightness` | `TonalChip`/`MetaChip` 使用现有颜色；`prism_ui.Theme.of` 的 `brightness` | 纯数据层，低风险；7 个分类色不在主题色板内，作为 `TonalChip` 的 `color/foregroundColor` 保留。 |
| `lib/widgets/document_card.dart:13-95` | `Material + InkWell`、`Container/BoxDecoration`、`Row`、`Icon`、`Text` | `Card(onPressed, child)` + `TonalChip(label: category, color: ..., foregroundColor: ...)` + `AppTextStyle` | `Card` 无 `label/accent` 参数，分类徽章要用 `TonalChip`；`Card` 自带 press/ink/sparkle，无需 `InkWell`；保留 2 行标题/4 行预览截断。 |
| `lib/widgets/tieba_rich_text.dart:95-199` | `InlineSpan`/`WidgetSpan`/`SelectableText.rich`、`Image.network`、`ClipOval`、`Text` | `SelectableText.rich`（prism_ui）或 `SelectionArea` + `Text.rich`；`AppTextStyle` | **中**：58 个表情映射与 `WidgetSpan` 是关键；prism_ui 的 `SelectableText.rich` 基于 EditableText，需验证 `WidgetSpan` 表情与选择行为；头像 fallback 保留。 |

---

## 4. 建议的全局组件映射策略

| 当前 Material/Custom | 首选 prism_ui 映射 | 迁移备注 |
| --- | --- | --- |
| `MaterialApp` | `PrismApp` | `PrismApp` 是 `WidgetsApp`；补 `ViewScope`/`UiLocalizations`；设置 `debugShowCheckedModeBanner: false`。 |
| `Scaffold` | `PrismScaffold` | 需要 `bar`；用 `ScaffoldBar` 包 `AppBar`；`foot` 放 `NavigationDock`；body 自动处理顶栏 inset。 |
| `AppBar` / `SliverAppBar` | `AppBar` + `ScaffoldBar` | `AppBar` 不是 `PreferredSizeWidget`；`SliverAppBar` 的浮动/吸附行为无直接对应，阅读页需保留 `NestedScrollView` 或接受固定 bar。 |
| `BottomNavigationBar` / `AppDock` | `NavigationDock`（浮动）或 `NavigationBar`（固定） | `NavigationDock` 只收 `Glyph`；`NavigationBar` 收 `Widget icon`；两者都会产生系统触感，需评估 `haptic` 开关。 |
| `Card` / `Material + InkWell` | `Card(onPressed, child)` | 自带 press/ink/sparkle；无 `label/accent`，分类徽章用 `TonalChip`。 |
| `ListTile` | `ListRow` | `title/subtitle/trailing` 都是 Widget，可放多行/自定义；需外面套 `Card` 或 `Surface`。 |
| `TextField` / `InputDecoration` | `TextField` / `SearchField` / `InputDialog` | 参数完整；`SearchField` 适合搜索页；`InputDialog` 适合单字段弹窗；`SecretTextFormField` 适合密码。 |
| `FilledButton`/`OutlinedButton`/`TextButton`/`IconButton` | 同名 prism_ui 组件 | 名字相同，注意 import 冲突；`TonalButton`/`TonalButtonGroup` 适合 app bar 动作。 |
| `FilterChip`/`ChoiceChip`/`ActionChip` | `Chip(label, selected, onPressed, opensMenu)` | `onSelected(bool)` 改成 `onPressed` + 自行翻转 selected。 |
| `InputChip(onDeleted)` | `Chip(label, onDeleted)` | 直接支持删除 X。 |
| `Switch` | `Switch` | 同名；`Checkbox`/`Slider` 同理。 |
| `AlertDialog` | `showFloatingDialog<T>` + `AlertDialog` | 返回 `Future<T?>`；`actions` 里 `Navigator.pop(value)`；`destructive` 标记危险操作；`hasFields` 用于输入框弹窗。 |
| `showModalBottomSheet<T>` | `showSheet<T>` / `showFormSheet<T>` / `showSnapSheet<T>` | 移动端 bottom sheet，桌面端 side/form sheet；返回 `Future<T?>`；detents 用 `SheetProps`。 |
| `SnackBar`/`ScaffoldMessenger` | `BannerHost.maybeOf(context)?.show(...)` | 无 hideCurrent；`BannerLevel.info/success/warning/error`；`onTap` 可跳转。 |
| `CircularProgressIndicator` | `ActivityIndicator` | 默认大小取自 `IconTheme`；可传 `size`/`color`/`semanticLabel`。 |
| `LinearProgressIndicator` | `LinearProgressIndicator(value: ...)` | `value == null` 为不确定进度；`minHeight` 可调。 |
| `ExpansionTile` | `SliverCollapsibleSection`/`CollapsibleHeader` 或 `Card` + 自定义 | prism_ui 无独立 ExpansionTile；sliver 版本要改列表结构。 |
| `MaterialPageRoute` | `CardPageRoute(builder: ...)` / `FadePageRoute` | `PrismApp` 默认 `CardPageRoute`；不再使用 Material 路由。 |
| `SelectableText.rich` | prism_ui `SelectableText.rich` / `SelectionArea` | 需验证 `WidgetSpan` 表情；`TiebaAvatar` 可保留。 |
| `Icon(Icons.*)` | `GlyphIcon(Glyphs.*)` 或自定义 `Glyph` | 内置 Glyphs 只有 20 个；现有 5 个 tab 图标需自定义或固定 `NavigationBar`。 |
| `Theme.of(context).colorScheme` | `context.colorScheme`（prism_ui 扩展） | 返回 prism `ColorScheme`；`surfaceContainer*` 角色仍存在；不要再导入 Material `Theme`。 |

---

## 5. 风险清单

| ID | 严重度 | 风险 | 影响文件 | 缓解建议 |
| --- | --- | --- | --- | --- |
| R1 | **Blocker** | `prism_ui 0.1.3` 要求 Dart `>=3.10.0`、Flutter `>=3.47.0`；应用 `sdk: ^3.0.0` 不满足 | `pubspec.yaml` | 提升 SDK 到 `^3.13.0`，补 `flutter: '>=3.47.0'`；再 `flutter pub get`。 |
| R2 | **Blocker** | `prism_ui` 与 Material 大量同名 API（`ThemeData`、`Theme`、`ColorScheme`、`Switch`、`Checkbox`、`TextField`、`Chip`、`Card`、`Divider`、`AppBar`、`NavigationBar`、`IconButton`、`FilledButton` 等），直接 import 会冲突 | 所有 UI 文件 | 统一策略：`import 'package:prism_ui/prism_ui.dart' as p;` 或对 `material.dart` 用 `hide`；不要在同一文件无前缀混用。 |
| R3 | **High** | `PrismApp` 是 `WidgetsApp`，不是 `MaterialApp`；Material-only 能力（`RefreshIndicator`、`ScaffoldMessenger`/`SnackBar`、`MaterialPageRoute`）没有对应物 | `main.dart`、`app.dart`、`forum_page.dart`、`reader_page.dart`、`settings_page.dart` | 迁移到 `BannerHost`/`CardPageRoute`；`RefreshIndicator` 需自写下拉刷新，或保留 Material 并补 `GlobalMaterialLocalizations` + `material.Theme` 的混合方案（需 spike）。 |
| R4 | **High** | 必须提供 `ViewScope` 与 `UiLocalizations`，否则组件 assert | `main.dart`/`app.dart` | 在 `PrismApp.builder` 加 `ViewScope`；实现 `UiLocalizations` 20 个字符串并注册 delegate；`supportedLocales` 加 `zh_CN`。 |
| R5 | **High** | `NavigationDock` 只接受 `Glyph`；现有 5 个 tab 用 `Icons.home/grid_view/public/star/storage`，内置 `Glyphs` 没有这些 | `app.dart`、`widgets/app_dock.dart` | 二选一：①为 5 个 tab 画自定义 `Glyph`（保留浮动 dock）；②改用 `NavigationBar`（接受 Widget icon，但变成固定底栏）。 |
| R6 | **Medium-High** | `NavigationDock`/`PressRegion`/`PressSurface`/`Popup` 内部无条件 `HapticFeedback`/`Feedback.forTap`，绕过 `AppScope.haptic` 开关 | `app.dart`、所有可点击组件 | 迁移前接受行为变化，或 fork/包装组件注入 `hapticEnabled`；设置页“点击震动”开关会失效。 |
| R7 | **Medium-High** | `PrismScaffold` 的 bar 是浮动/固定 header，不是 sliver；`SliverAppBar` 的 `floating/snap/pinned` 无法直接保留 | `reader_page.dart`、`thread_page.dart`、`forum_page.dart` | 保留 `NestedScrollView` + Material `SliverAppBar`（混合方案），或改用 `PrismScaffold` 接受固定 bar。 |
| R8 | **Medium** | `ExpansionTile` 分组在 prism_ui 中只有 sliver 版 `SliverCollapsibleSection`/`CollapsibleHeader`，无独立 widget | `glossary_page.dart`、`settings_page.dart` | 改列表为 `CustomScrollView` + sliver 分组，或保留 Material `ExpansionTile` 并处理主题/本地化。 |
| R9 | **Medium** | `RefreshIndicator` 是 Material-only，prism_ui 无下拉刷新 | `tieba/forum_page.dart` | 自写下拉刷新（`NotificationListener` + `ActivityIndicator`），或保留 Material 并补 `GlobalMaterialLocalizations`/`material.Theme`。 |
| R10 | **Medium** | `SelectableText.rich` + `WidgetSpan` 表情/头像在 prism_ui 的 EditableText 实现下需验证 | `widgets/tieba_rich_text.dart`、`thread_page.dart` | 做 spike：表情是否可选中、复制、图片是否渲染；必要时保留 Material `SelectableText.rich` 或改用 `SelectionArea` + `Text.rich`。 |
| R11 | **Medium** | `PrismScaffold` body 已处理顶栏/底部 inset；现有页面又用 `SafeArea`/固定 `padding`（bottom 96/140），会双重留白 | 所有页面 | 迁移时移除重复 `SafeArea`/bottom padding，改用 `context.bottomInset`/`NavigationDock.insetOf(context)`。 |
| R12 | **Medium** | 10 套主题映射到 `ColorStyle` 需设计决策；`tieba_black` 与 `monochrome` 可能接近，`rose/pink/red` 可能同色系 | `theme.dart`、`settings_page.dart` | 建立 `themeId -> (seed, ColorStyle)` 映射表；保留 `AppThemeOption.seed` 用于主题 chip 圆点。 |
| R13 | **Medium** | 许可证：`prism_ui` 是 **GPL-3.0**；当前应用没有 LICENSE 文件 | 发布/分发 | 发布前确认 GPL 合规（源码开放/同许可证/保留 NOTICE）；如不能接受，需法务评估或改用其他库。 |
| R14 | **Low-Medium** | `AppTextStyle` 是 iOS Dynamic Type 固定阶梯，现有大量 10/11/12/13/14/15/16/17/19/22/23 自定义字号 | 所有页面 | 建立字号映射表，不要机械替换；必要时用 `AppTextStyle.custom`。 |
| R15 | **Low** | 版本策略：pub 0.1.3 与 GitHub main（含未发布修复）不一致 | 依赖管理 | 使用 `prism_ui: ^0.1.3`；若用 path/submodule，固定 commit 并在 PR 记录。 |

---

## 6. 建议迁移顺序与验证清单

### 6.1 迁移顺序

1. **依赖与入口**：提升 SDK/Flutter 约束，添加 `prism_ui: ^0.1.3`；用 `PrismApp` 替换 `MaterialApp`；在 `builder` 加 `ViewScope`；实现 `UiLocalizations` 并注册。
2. **主题桥接**：`buildTheme` 改为 `prism_ui.ThemeData` + `prism_ui.ColorScheme.fromSeed`；建立 10 套 `themeId -> (seed, ColorStyle)` 映射。
3. **应用壳**：`PrismScaffold` + `ScaffoldBar` + `AppBar`；`AppDock` 改 `NavigationDock`（先解决 Glyph）或 `NavigationBar`；统一 bottom inset。
4. **低风险原子组件**：`Divider`、`Card`、`TonalChip`/`MetaChip`、`Chip`、`FilledButton`/`OutlinedButton`/`TextButton`、`ActivityIndicator`、`LinearProgressIndicator`、`ListRow`。
5. **表单与弹层**：`TextField`/`SearchField`/`InputDialog`；`showFloatingDialog<T>`、`showSheet<T>`、`showFormSheet<T>`；`BannerHost` 替代 SnackBar。
6. **页面组**：主页面组（home/books/browse/collection/glossary/settings）→ 贴吧组（forum/thread/user/login/photo）。
7. **Material-only 收尾**：`RefreshIndicator`、`SliverAppBar`、`ExpansionTile`、`SelectableText.rich`、`ScaffoldMessenger` 逐个 spike 决定“自写/保留 Material/混合”。

### 6.2 迁移后必须验证

- `flutter pub get` 无 SDK 约束冲突；`flutter analyze` 无新增错误。
- 5 个 dock 页切换、滚动隐藏/回显、首页快捷入口跳转分类/名词解释。
- 书库分页、滚动位置恢复、来源/月份/日期筛选互斥与重置。
- 搜索页自动聚焦、三种搜索模式、分页“加载更多”、历史 chip 点击。
- 收藏简记新建/编辑/滑动删除确认、WebDAV 配置/备份/恢复、更新检查与镜像选择。
- 贴吧登录、切吧缓存、下拉刷新、楼层分页、楼中楼展开、楼层导入确认与结果返回。
- 图片查看器左右滑/缩放/关闭、表情 `#(x)` 渲染与复制正文。
- 明暗主题切换、10 套主题切换、点击震动开关是否仍生效。
- `BannerHost` 与 `NavigationDock` 是否重叠；`PrismScaffold` 顶栏/底部 inset 是否双重留白。

---

## 7. 资料来源

- [prism_ui GitHub 仓库](https://github.com/chen08209/prism_ui)
- [prism_ui pub.dev 页面](https://pub.dev/packages/prism_ui)
- [pub.dev API 元数据](https://pub.dev/api/packages/prism_ui)
- [CHANGELOG](https://pub.dev/packages/prism_ui/changelog)
- [README](https://github.com/chen08209/prism_ui/blob/main/README.md)
- [pubspec.yaml](https://github.com/chen08209/prism_ui/blob/main/pubspec.yaml)
- [LICENSE](https://github.com/chen08209/prism_ui/blob/main/LICENSE) / [NOTICE](https://github.com/chen08209/prism_ui/blob/main/NOTICE)
- 源码：[app.dart](https://github.com/chen08209/prism_ui/blob/main/lib/app.dart)、[scaffold.dart](https://github.com/chen08209/prism_ui/blob/main/lib/scaffold.dart)、[theme_data.dart](https://github.com/chen08209/prism_ui/blob/main/lib/theme_data.dart)、[color.dart](https://github.com/chen08209/prism_ui/blob/main/lib/color.dart)、[color_scheme.dart](https://github.com/chen08209/prism_ui/blob/main/lib/color_scheme.dart)、[navigation_dock.dart](https://github.com/chen08209/prism_ui/blob/main/lib/navigation_dock.dart)、[navigation_bar.dart](https://github.com/chen08209/prism_ui/blob/main/lib/navigation_bar.dart)、[card.dart](https://github.com/chen08209/prism_ui/blob/main/lib/card.dart)、[list_row.dart](https://github.com/chen08209/prism_ui/blob/main/lib/list_row.dart)、[chip.dart](https://github.com/chen08209/prism_ui/blob/main/lib/chip.dart)、[segmented_control.dart](https://github.com/chen08209/prism_ui/blob/main/lib/segmented_control.dart)、[search_field.dart](https://github.com/chen08209/prism_ui/blob/main/lib/search_field.dart)、[text_field.dart](https://github.com/chen08209/prism_ui/blob/main/lib/text_field.dart)、[dialog.dart](https://github.com/chen08209/prism_ui/blob/main/lib/dialog.dart)、[sheet.dart](https://github.com/chen08209/prism_ui/blob/main/lib/sheet.dart)、[banner.dart](https://github.com/chen08209/prism_ui/blob/main/lib/banner.dart)、[l10n.dart](https://github.com/chen08209/prism_ui/blob/main/lib/l10n.dart)
- 本地只读审计：`lib/**/*.dart` 共 31 个文件（UI 相关 20 个逐行通读）、`pubspec.yaml`、`flutter --version`；`prism_ui` 克隆于临时目录 `E:\dsh\.tmp\prism_ui`（commit `d0cc183`），未改动应用仓库。
