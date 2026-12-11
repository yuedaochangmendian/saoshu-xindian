# AGENTS.md

本仓库包含两个应用版本：`app/` 为 Java 原生版；`flutter/` 为 Flutter 版（当前活跃开发）。

## Flutter 版（主要工作目录）

- 工具链固定为 Flutter 3.50.0 / Dart 3.14.0；Android 使用 Gradle 9.5.0-all、AGP 9.3.1、KGP 2.4.20、JDK 17。CI `.github/workflows/flutter-release.yml` 与本机配置一致。
- UI 已全面迁移到 `prism_ui 0.1.3`（GPL-3.0）。`PrismApp` + `p.ViewScope` 为应用壳；`PrismPageBar` 是共享顶栏；`NavigationDock` + 自绘 Glyph 为底栏；旧 Material 兼容桥与 Bettbox `AppDock` 已删除。
- `lib` 内 `package:flutter/material.dart` 仅允许精确 `show Icons/Colors` 引入；勿引入全包 material import 或重建兼容桥。
- 源码版本以 `flutter/pubspec.yaml` 为准（当前 `4.11.0-pre1+121`）；README 与发布说明同步以该文件为准。
- 仓库根 `LICENSE`（GPL-3.0 全文）与 `NOTICE`（含上游 `prism_ui` NOTICE 摘录）为发布合规材料，禁止删除。

## 验证与发布约束

- 验证命令：`flutter pub get`、`flutter analyze --no-fatal-infos`、`flutter test`、`flutter build apk --release`；`flutter analyze` 默认会把 15 条 info 视为 fatal，本地用 `--no-fatal-infos`。
- 真机交互回归清单见 `flutter/docs/prism_ui_verification.md` §7，尚未执行。
- **禁止**未经用户明确批准执行 `git push`、dispatch CI 或创建/发布 GitHub Release；agent 只准备发布物与清单。
- `thronebox/` 是独立的嵌套 git 仓库，与本任务无关，勿纳入提交或 diff。

## 文档

`flutter/docs/` 依次为审计、迁移方案、工具链修复、W7 清理/合规、验证报告、发布准备与风险清单。
