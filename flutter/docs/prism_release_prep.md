# Prism UI 迁移：发布准备与风险清单（t7）

- 日期：2026-12-11
- 状态：**发布准备完成，未推送、未 dispatch CI、未创建 Release**
- 源码版本：`flutter/pubspec.yaml` = `4.11.0-pre1+121`（用户 2026-12-11 指示本地构建 pre 并上传）
- 工具链：Flutter 3.50.0 / Dart 3.14.0；Gradle 9.5.0-all / AGP 9.3.1 / KGP 2.4.20 / JDK 17

## 1. 全量 diff 复核

### 1.1 范围统计

- 已跟踪文件：**29 files changed, 2735 insertions(+), 2891 deletions(-)**。
- 新增/更新（含已跟踪文件的修改）：`LICENSE`、`NOTICE`、`AGENTS.md`、根 `README.md` / `flutter/README.md`、`flutter/docs/`（6 份报告）、`flutter/lib/l10n/`、`flutter/lib/widgets/prism_app_bar.dart`、`prism_dock.dart`、`prism_refresh.dart`。
- 删除：`flutter/lib/widgets/app_dock.dart`（旧 Bettbox dock）；临时兼容桥 `legacy_material_bridge.dart` 原为未跟踪新文件，已彻底删除。

### 1.2 变更分类（确认无业务逻辑改动）

| 类别 | 文件 | 判定 |
| --- | --- | --- |
| UI 代码 | `lib/app.dart`、`lib/main.dart`、`lib/theme.dart`、`lib/pages/**`（13 个）、`lib/widgets/**`（4 个）、新增 `l10n/prism_ui_zh.dart` 与 3 个 prism 共享组件 | 仅组件/主题/布局/本地化替换 |
| 数据/网络/服务层 | `lib/data/**`、`lib/network/**`、`lib/services/**`、`lib/prefs.dart`、`test/**` | **零改动**（不在 `git diff --name-only` 中） |
| 构建/工具链 | `pubspec.yaml`/`pubspec.lock`、`android/build.gradle.kts`、`settings.gradle.kts`、`gradle.properties`、wrapper、CI workflow | 依赖与版本号升级，无业务代码 |
| 合规/文档 | 根 `LICENSE`/`NOTICE`/`AGENTS.md`/`README.md`、`flutter/README.md`、`flutter/docs/**` | 新增与同步 |

复核证据：

- 对全部变更 Dart 文件做 `getString/getBool/setString/setBool/remove/invokeMethod('键名')` 集合比对：**前后完全一致**（无偏好键或 MethodChannel 名称变化）。
- t6 已核对 `app`/`system` MethodChannel 7 个方法 ↔ Kotlin 7 个分支全匹配；启动链路静态无未解析引用。
- DB/HTTP/加密/文件路径调用仅在格式化层面移动（`TiebaImporter.importThreads`、`AppDatabase.instance.database`、`SecureStore.get('tieba_bduss'/'stoken')`、`UpdateService.applyMirror` 等均保持原参数与语义）。
- 无 `build/`、`flutter/build/`、`flutter/.dart_tool/`、`.tmp/`、缓存文件进入改动清单（被 `.gitignore` 排除）。
- `thronebox/` 是**独立的嵌套 git 仓库**（含 `.git/`），git 状态为未跟踪目录，未加入任何改动，`git diff --cached` 为空（无暂存内容）；本轮未触碰。

### 1.3 非纯视觉、需登记的交互变化

| 项 | 变化 | 性质 |
| --- | --- | --- |
| R7 | 正文详情页 `SliverAppBar(floating/snap)` → `p.PrismScaffold` 固定顶栏 | 滚动行为变化；方案 §2.3 允许的二期债务 |
| R8 | 设置页 `ExpansionTile` → `p.Card + p.ListRow + AnimatedSize`；原 Bettbox dock → `NavigationDock` | 折叠动画/底栏交互变化，业务逻辑不变 |
| t4 | 收藏页滑动删除合并为一次确认（原实现会连续弹两次） | 交互修复，非数据逻辑变化 |
| O2 | dock 触感开关对 prism `NavigationDock` 无效（组件内部无条件震动） | 已知差异，待用户决策 |

## 2. pubspec.lock 复核

- `grep -o 'url: "[^"]*"' pubspec.lock | sort | uniq -c` → **79 条，全部 `https://pub.dev`**；无 `flutter-io.cn`、无 localhost/mirror、无 `git`/`path` source。
- source 分布：79 `hosted` + 5 `sdk`；`prism_ui 0.1.3` 为 hosted 且带 sha256，未 vendor / 未 path 覆盖。
- 结论：**无本机镜像污染**。

## 3. README / AGENTS / 版本号同步

- 仓库根 `README.md`：更新 Flutter 版说明为当前源码版本 `4.10.3+120`（移除过时的 “latest v4.2.3” 表述），功能标题改为当前版本；主题描述改为 10 套 + `prism_ui 0.1.3` + `NavigationDock`；新增「Flutter 版构建与合规」段（工具链、GPL、状态、文档索引）。
- `flutter/README.md`：由 Flutter 模板替换为项目说明（版本、工具链、构建命令、迁移状态、文档索引）。
- 仓库根 `AGENTS.md`：原先不存在，本轮新增；记录工具链、UI 迁移现状、material import 约束、验证命令、禁止 push/dispatch/发布、`thronebox/` 排除说明。
- 版本号：三处文档统一以 `pubspec.yaml` 的 `4.11.0-pre1+121` 为唯一事实源；版本号依据 §7 的用户决定。

## 4. 发布说明（草稿，待批准后使用）

**标题**：扫书新典 v4.11.0-pre1（Flutter 版 Prism UI 预览）

**变更摘要**

- UI 全面替换为 `prism_ui 0.1.3`：`PrismApp` 应用壳、`PrismScaffold` / 共享 `PrismPageBar` 顶栏、`NavigationDock` + 5 个自绘 Glyph 底栏、prism 主题/卡片/对话框/进度/下拉刷新组件；旧 Material 兼容桥与 Bettbox `AppDock` 已删除。
- 主题：10 套种子色 × 明暗，TiebaLite 官方五色用 `ColorStyle.vivid`、基础五色与高级黑用 `ColorStyle.tinted`（用户 2026-12-11 指定）；深色模式跟随系统；内置 Prism 中文文案。
- 页面：首页/书库/搜索/收藏/正文/名词解释/设置/贴吧登录与贴吧 5 页均已迁移；数据、备份、WebDAV、贴吧抓取与导入、MethodChannel 逻辑保持不变。
- 工具链：Flutter 3.50.0 / Dart 3.14.0；Android Gradle 9.5.0、AGP 9.3.1、KGP 2.4.20、JDK 17；CI 同步为 Flutter 3.50.0 / Java 17。
- 合规：`prism_ui 0.1.3` 为 GPL-3.0；仓库根 `LICENSE`、`NOTICE` 已随源码提供，源码仓库 `https://github.com/yuedaochangmendian/saoshu-xindian`。

**兼容与升级**

- 与原生版同包名，覆盖安装继承原数据库、收藏与设置；无数据迁移、schema 未改。
- 本地 release APK 为 debug keystore 签名，仅供验证；正式分发以 CI 重签产物为准。
- CI 仍为 `workflow_dispatch` 预发布，需用户批准后才可触发。

## 5. 验证摘要（来自 t6 / t8）

| 项 | 结果 |
| --- | --- |
| `flutter analyze --no-fatal-infos` | EXIT=0，0 error/warning，15 info |
| `flutter test` | EXIT=0（1/1，但为 placeholder，无行为覆盖） |
| `flutter build apk --release` | EXIT=0，`app-release.apk` 185,873,054 B（177.3 MiB），SHA-256 `0e8dfd43c84f265209bdfe9eebcb2aee33b0b4a3a9afeb685b43cc073780d507`，minSdk24 / targetSdk36 |
| `flutter build apk --debug`（t10） | EXIT=0，307,058,936 B |
| material import | 11 处，全部精确 `show`，无非精确 import |
| LICENSE/NOTICE | 35,149 B / 2,025 B，已就位 |

## 6. 风险清单（按优先级）

| ID | 级别 | 风险/观察 | 处置建议 |
| --- | --- | --- | --- |
| M1–M10 | **发布前必做** | 真机交互回归未执行（冷启动/主题/底栏/搜索/贴吧/WebDAV/备份/恢复/更新/图标等清单见 `prism_ui_verification.md` §7）；无 iOS 构建 | 在 Android 真机逐项执行并回填；iOS 暂不作为本次发布范围 |
| O2 | 中 | dock 触感开关无法关闭 prism 组件内置震动 | 一期接受并在发布说明登记；若否决按方案 ①vendor 补丁 ②固定底栏 ③放弃反馈 顺序处理 |
| O1 | 中 | 5 个手绘 Glyph 尚未真机视觉评审 | 真机回归时核对尺寸/着色/选中态 |
| O3 | 低 | 10 套主题的 `ColorStyle` 已按用户指示改为 vivid/tinted 分组（原统一 soft） | 真机 10×2 截图对比确认观感；如个别主题不合适再微调 |
| V1 | 低 | 原始 `flutter analyze` 因 15 info 默认 fatal 返回 EXIT=1 | CI 已用 `--no-fatal-infos`；本地同样加 flag |
| V2 | 中 | `flutter test` 为 placeholder，无行为覆盖 | 真机回归是必须替代门禁；建议后续补关键流程 widget test |
| V3 | 低 | `dart format` 只读检查 35 文件中有 15 个会变（含迁移外文件） | **不作为门禁**；本轮未对迁移外文件格式化，避免无关 diff |
| V4 | 低 | 构建警告：KGP 未来迁移提醒、Java 源/目标值 8 过时 3 条、图标 tree-shake | 已核实 `android/app/build.gradle.kts` 的 `compileOptions` 与 `jvmTarget` 均为 17；单独执行 `:app:compileDebugJavaWithJavac --info` 未出现“源/目标值 8”告警，故该告警非来自 app 模块，来自第三方插件/工具链默认；KGP 迁移属后续工作，均不阻断 |
| V5 | 低 | 本地 release APK 用 debug keystore 签名；CI 签名 pin `build-tools/35.0.1` | 本地产物仅验证；CI runner 的 35.0.1 可用性需 dispatch 时确认（本机已存在） |
| GPL | 中 | `prism_ui` 为 GPL-3.0，分发需同许可证并保留 NOTICE/源码义务 | LICENSE/NOTICE 已就位；若后续 vendor 补丁，固定 commit 并附补丁说明 |

## 7. 下一步发布清单（需用户逐项确认）

1. **版本号（已采用）**：`4.11.0-pre1+121`。UI 框架与全页面组件系统性替换属 `minor` 级变更，按用户指示以 pre 预览版发布；正式版另行确认。
2. **真机回归**：完成 `docs/prism_ui_verification.md` §7 的 M1–M10，记录设备/系统版本与结果；未通过前不进入正式发布。
3. **用户明确批准**：CI 为 `workflow_dispatch`，创建/发布 GitHub Release 与是否 push 必须由用户明确批准；本轮**未** push、**未** dispatch、**未**创建 Release。
4. **发布前最后核对**：本地 `flutter analyze --no-fatal-infos`、`flutter test`、`flutter build apk --release` 再跑一遍；确认签名产物来自 CI；确认发布说明中的版本与 `pubspec.yaml` 一致。
5. **后续债务**（不阻断本次）：dock 触感开关（O2）、Glyph 视觉评审（O1）、主题 `ColorStyle` 细化（O3）、Prism 本地化替代 `GlobalMaterialLocalizations` deprecation、KGP → built-in Kotlin 迁移。
