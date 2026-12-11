# 扫书新典 · Flutter 版

离线扫书资料阅读器的 Flutter 实现，位于仓库 `flutter/` 目录；与原生版共用包名 `com.saoshu.xindian`，覆盖安装可继承原有数据库、收藏与设置。

当前源码版本：`4.11.0-pre2+122`（`pubspec.yaml`）。UI 已全面迁移到 `prism_ui 0.1.3`（无 Material 残留），配置页为 FlClash 式布局，构建支持 `lite`（不含数据库，~52MB）与 `full`（含库，~176MB）双 flavor，以 **v4.11.0-pre2 预览版**发布；正式版需用户另行确认。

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

`flutter analyze` 当前 0 error / 15 info（均为 SDK 级 deprecation 或既有风格提示）。本地 release APK 使用 debug keystore 签名，仅供验证；正式分发以 CI 签名为准。

## UI 迁移状态

- 应用壳：`PrismApp` + `p.ViewScope`，兼容桥已删除
- 导航：`p.NavigationDock` + 5 个自绘 `Glyph`（旧 Bettbox `AppDock` 已删除）
- 页面：主页面组与贴吧页面组均使用 `PrismScaffold` / `PrismPageBar`；正文页顶栏由原来的浮动 `SliverAppBar` 改为固定栏
- 主题：10 套种子色 × 明暗 → `prism_ui.ColorScheme.fromSeed`；TiebaLite 官方五色（深海蓝/少女粉/新年红/星空紫）用 `ColorStyle.vivid`，基础五色与高级黑用 `ColorStyle.tinted`
- 仓库根 `LICENSE` / `NOTICE` 提供 GPL-3.0 合规材料

## 文档索引

- `docs/prism_ui_audit.md`：组件与页面审计
- `docs/prism_migration_plan.md`：主题/组件映射与 W0–W7 迁移方案
- `docs/prism_toolchain_fix.md`：Flutter 3.50.0 / Gradle 工具链修复
- `docs/prism_cleanup_report.md`：W7 清理与 GPL 合规
- `docs/prism_ui_verification.md`：构建、静态检查与真机回归清单
- `docs/prism_release_prep.md`：发布说明与风险清单（本轮交付）
