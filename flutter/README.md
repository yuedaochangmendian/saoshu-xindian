# 扫书新典 · Flutter 版

离线扫书资料阅读器的 Flutter 实现，位于仓库 `flutter/` 目录；与原生版共用包名 `com.saoshu.xindian`，覆盖安装可继承原有数据库、收藏与设置。

当前源码版本：`4.11.0-pre5+125`（`pubspec.yaml`）。UI 基于 `prism_ui 0.1.3` 并全量对齐 FlClash 风格（dock 图标/字重、顶栏按钮组、选项弹出菜单、简记拖拽排序、暗色 elevated 表面、简中字体回退、自绘 Glyph 几何），构建支持 `lite`（不含数据库，~52MB）与 `full`（含库，~176MB）双 flavor。**v4.11.0-pre5 尚未发布**，推送与发版需用户明确批准；正式版需用户另行确认。

## 工具链与依赖

- Flutter 3.50.0 / Dart 3.14.0（CI 与本机一致）
- Android：Gradle 9.5.0-all、AGP 9.3.1、Kotlin Gradle Plugin 2.4.20、JDK 17（`android.builtInKotlin=false` / `android.newDsl=false`）
- UI：`prism_ui ^0.1.3`（GPL-3.0）；本地化为 `flutter_localizations` + 内置 `ZhUiLocalizations`

## 构建与验证

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

`flutter analyze` 当前 0 error / 2 info（tieba_client 既有 initializing-formal 风格提示）。`flutter test` 10 项回归全绿（布局矩阵 393/360/320 × 字号 1.0/1.3/2.0 × 明暗、顶栏留白、筛选语义、拖拽排序、减弱动效、图标可绘、对比度 ≥4.5:1）。本地 release APK 使用 debug keystore 签名，仅供验证；正式分发以 CI 签名为准。

## UI 迁移状态

- 应用壳：`PrismApp` + `p.ViewScope`，兼容桥已删除
- 导航：派生版 `NavigationDock`（`widgets/prism_navigation_dock.dart`，上游 0.1.3 副本 + 标签 12sp/w600 + 选中弹跳）+ 5 个 FlClash 几何 `Glyph`
- 页面：主页面组与贴吧页面组均使用 `PrismScaffold` / `PrismPageBar`（多按钮自动收进 `TonalButtonGroup`）；正文页顶栏由原来的浮动 `SliverAppBar` 改为固定栏
- 主题：10 套种子色 × 明暗 → `prism_ui.ColorScheme.fromSeed` + 暗色 `elevated` 抬升 + `appFontFamilyFallback` 简中回退；TiebaLite 官方五色用 `ColorStyle.vivid`，基础五色与高级黑用 `ColorStyle.tinted`
- 交互：配置选项行 `PopupAnchor` 弹出菜单、简记 `PrismReorderableListView` 拖拽排序（顺序存 prefs）、筛选芯片随字号换行、减弱动效即时收合
- 仓库根 `LICENSE` / `NOTICE` 提供 GPL-3.0 合规材料

## 文档索引

- `docs/prism_ui_audit.md`：组件与页面审计
- `docs/prism_migration_plan.md`：主题/组件映射与 W0–W7 迁移方案
- `docs/prism_toolchain_fix.md`：Flutter 3.50.0 / Gradle 工具链修复
- `docs/prism_cleanup_report.md`：W7 清理与 GPL 合规
- `docs/prism_ui_verification.md`：构建、静态检查与真机回归清单
- `docs/prism_release_prep.md`：发布说明与风险清单（本轮交付）
