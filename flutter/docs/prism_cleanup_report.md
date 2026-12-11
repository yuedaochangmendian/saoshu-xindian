# Prism 迁移 W7 清理与 GPL 合规报告

- 日期：2026-12-11
- 任务：t8（W7 清理与 GPL 合规材料）
- 范围：Flutter 工程 `E:\hu\work\app\flutter` 与 Git 仓库根 `E:\hu\work\app`
- 工具链：`E:\hu\toolchain\flutter-3.50.0`（Flutter 3.50.0 / Dart 3.14.0）
- 前置门禁：t10 已完成（`pub get` / `build bundle --debug` / `build apk --debug` 均 EXIT=0，`app-debug.apk` 307,058,936 B），captain 已正式放行删桥。

## 1. 代码清理（已完成）

### 1.1 实际删除 / 修改的文件

| 动作 | 文件 | 说明 |
| --- | --- | --- |
| 删除 | `flutter/lib/widgets/legacy_material_bridge.dart` | W2–W7 临时 Material 兼容桥，已无任何引用 |
| 删除 | `flutter/lib/widgets/app_dock.dart` | 旧 Bettbox 自绘胶囊 dock（L2 回退保险），W7 统一清理 |
| 修改 | `flutter/lib/theme.dart` | 删除仅服务兼容桥的 `buildTheme`；全包 `package:flutter/material.dart` 改为 `package:flutter/widgets.dart` |
| 修改 | `flutter/lib/main.dart` | 移除桥 import；`PrismApp.builder` 只保留 `p.ViewScope` 包裹 navigator |
| 修改 | `flutter/lib/pages/settings_page.dart` | `ExpansionTile`/`Material` → `p.Card(inert:true)` + `p.ListRow` + `AnimatedSize` + `Semantics/GestureDetector`；import 收窄为 `show Icons` |
| 修改 | `flutter/lib/pages/reader_page.dart` | `NestedScrollView + SliverAppBar + BackButton` → `p.PrismScaffold` + `PrismPageBar.of` + `PrismPageBar.backButton`；import 收窄为 `show Icons` |
| 修改 | `flutter/lib/widgets/prism_dock.dart` | 仅清理指向已删除 `AppDock` 的过时注释 |

`grep -rn 'LegacyMaterialBridge\|legacy_material_bridge\|buildTheme\|app_dock\|AppDock' flutter/lib`：**无任何运行时引用残留**（仅历史文档提到旧文件名）。

### 1.2 兼容桥运行时依赖清零依据

删桥前逐项确认：`grep -rn 'Theme\.of(\|ScaffoldMessenger\|SnackBar(' flutter/lib` 在待删文件之外无命中；settings / reader 两个最后依赖桥内 material `Theme` 的页面已改 prism 组件。删除后全仓无 material-only 组件依赖。

### 1.3 CI 对齐（必修项）

`.github/workflows/flutter-release.yml`（仓库根）：

| 项 | 原值 | 现值 | 依据 |
| --- | --- | --- | --- |
| `flutter-version`（L31） | `3.35.4` | **`3.50.0`** | prism_ui 0.1.3 要求 Flutter >=3.47.0；本机/项目验证工具链为 3.50.0 |
| `java-version`（L26） | `21` | **`17`**（temurin） | 本机验证与 `app/build.gradle.kts` 均为 `VERSION_17` / `JVM_17` |
| release notes（L144） | 「Flutter 3.35.4」 | **「Flutter 3.50.0」** | 与实际构建工具链一致 |

实际生效的 Gradle/AGP/Kotlin 版本来自工程文件（workflow 不单独 pin，随 `flutter build` 使用）：

- Gradle：`gradle-9.5.0-all`（`android/gradle/wrapper/gradle-wrapper.properties`）
- AGP：`9.3.1`（`android/settings.gradle.kts`）
- Kotlin（KGP）：`2.4.20`（`android/settings.gradle.kts`），JVM target `17`
- Java：`17`（`app/build.gradle.kts` `VERSION_17`）

其余步骤复核后无需同步：checkout v7、setup-java v6、db-latest 还原与 SQLite 校验、pubspec 版本读取、`flutter pub get`、`flutter analyze --no-fatal-infos`、`flutter build apk --release`、失败日志上传、zipalign/apksigner（build-tools 35.0.1）、`gh release create` 预发布。`android.yml`（原生版）与 `release.yml` 未改动。

### 1.4 GPL-3.0 合规材料（已完成）

- 仓库根新增 `LICENSE`：GPL-3.0 全文（35,149 字节，与 `chen08209/prism_ui` v0.1.3 上游 LICENSE 逐字一致）。
- 仓库根新增 `NOTICE`：本项目 GPL-3.0 声明、源码仓库地址、依赖来源与版本（`prism_ui ^0.1.3`）、上游 NOTICE 原文摘录（material_color_utilities Apache-2.0；material_new_shapes / super_sliver_list / navigator_resizable MIT；Flutter ink_sparkle BSD-3-Clause），以及后续 vendor 补丁必须固定 commit、随附 LICENSE/NOTICE 的义务说明。
- 用户已明确接受 GPL-3.0（方案 D0/D1）；本次只准备材料，不执行上传/发布。

### 1.5 明确未执行项（受 captain 分工约束）

- 未修改 `pubspec.yaml` / `pubspec.lock`（t10 负责，已把 `flutter:` 约束提到 `>=3.50.0`；`prism_ui 0.1.3` 保持 hosted pub.dev）。
- `flutter_localizations` 依赖与 `uses-material-design: true` 暂保留：`main.dart` 仍引用 `GlobalMaterialLocalizations` / `GlobalCupertinoLocalizations` 代理，且 11 个文件仍精确 `show Icons`；其清理需在发布前单独评估，不影响本次验证。
- 未改 `android/gradle.properties`、gradle wrapper、`third_party/`；未 push、未 dispatch Release。

## 2. 验证记录（删桥后最终门禁）

| 命令 | 结果 |
| --- | --- |
| `dart format --output=none --set-exit-if-changed`（本次改动 5 文件） | 0 changed，格式通过 |
| `flutter analyze`（全仓，Flutter 3.50.0） | **0 error，15 info**（均为 `package:flutter/material.dart` 精确导入的 deprecation 提示 13 条 + `tieba_client.dart` 2 条 `prefer_initializing_formals`）；无任何 error/warning |
| `flutter test`（Flutter 3.50.0） | `All tests passed!`（1/1） |
| `flutter build bundle --debug`（删桥后，Flutter 3.50.0） | **EXIT=0**，删除兼容桥后仍可完整编译打包 |
| `grep -n 'url:' pubspec.lock`（只读） | 全部 `https://pub.dev`；无本机镜像/path/git 污染 |

### 2.1 全仓 material import grep 结果

`grep -rn "package:flutter/material.dart" flutter/lib` → **11 处，全部为精确 `show` 引入，无全包 import**：

```
lib/widgets/category_style.dart:3:  import 'package:flutter/material.dart' show Colors, Icons;
lib/pages/browse_page.dart:1:      import 'package:flutter/material.dart' show Icons;
lib/pages/collection_page.dart:1:  import 'package:flutter/material.dart' show Icons;
lib/pages/home_page.dart:1:        import 'package:flutter/material.dart' show Icons;
lib/pages/reader_page.dart:1:      import 'package:flutter/material.dart' show Icons;
lib/pages/settings_page.dart:4:    import 'package:flutter/material.dart' show Icons;
lib/pages/tieba_login_page.dart:3: import 'package:flutter/material.dart' show Icons;
lib/pages/tieba/forum_page.dart:1:  import 'package:flutter/material.dart' show Icons;
lib/pages/tieba/photo_viewer.dart:1:import 'package:flutter/material.dart' show Icons;
lib/pages/tieba/thread_page.dart:1:import 'package:flutter/material.dart' show Icons;
lib/pages/tieba/user_page.dart:1:  import 'package:flutter/material.dart' show Icons;
```

删桥前为 14 处（含 3 处非精确：`theme.dart` 全包、`app_dock.dart` 全包、`legacy_material_bridge.dart` `as`）；删除/收窄后 **3 处非精确已归零**。剩余 11 处为 `Icons`/`Colors` 的精确 show，属方案 §2.3 允许的保留项（prism 内置 Glyph 未覆盖全部动作图标）。

## 3. 发布说明要点与风险清单

- 依赖来源：`prism_ui ^0.1.3`（GPL-3.0，`https://github.com/chen08209/prism_ui`）；构建工具链 Flutter 3.50.0 / Dart 3.14.0 / Gradle 9.5.0 / AGP 9.3.1 / Java 17（CI 与本机一致）。
- 已知差异 / 债务：
  - **R7**：正文详情页由 `SliverAppBar` floating/snap 改为 `p.PrismScaffold` 固定顶栏（滚动行为变化，方案 §2.3 允许的二期债务）。
  - **R8**：设置页折叠组由 Material `ExpansionTile` 改为 prism `Card + ListRow + AnimatedSize`（展开动画与 ink 视觉差异，交互语义保留）。
  - **O2**：dock 触感开关对 prism `NavigationDock` 无效（组件内部无条件 `HapticFeedback.selectionClick()`）。
  - **O1**：5 个手绘 Glyph 待真机视觉评审；**O3**：10 套主题一期统一 `ColorStyle.soft`。
  - 剩余 11 处精确 `show Icons` 与 `flutter_localizations`/`uses-material-design` 保留项见 §1.5。
- 合规义务：GPL-3.0 同许可证分发、保留 LICENSE/NOTICE、提供源码获取方式；如后续 vendor 补丁必须固定 commit 与补丁说明。
- 发布门禁：本次只准备材料；上传/发布由用户另行决定，t7 不代为发布。
