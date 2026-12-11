# prism_ui 编译阻断与 Gradle 工具链修复（t10）

- 日期：2026-12-11（Asia/Hong_Kong）
- 仓库：`E:\hu\work\app\flutter`
- 结论：**采用 Flutter 3.50.0 升级路线，不 vendor、不 path 补丁**；`prism_ui: ^0.1.3` 保持 pub.dev hosted。机器 `PATH` / `env.sh` / `env.ps1` 未修改，所有命令使用绝对路径 `E:\hu\toolchain\flutter-3.50.0\bin\flutter.bat`。

---

## 1. 两个阻断的根因

### 1.1 `ScrollCacheExtent` 未导出（Dart kernel 编译失败）

- `prism_ui 0.1.3` 的以下文件只 import `package:flutter/widgets.dart`，却使用了 `ScrollCacheExtent`：
  - `lib/route_motion_hold.dart:188,206,207`
  - `lib/prism_list.dart:191`
  - `lib/keyed_animated_list.dart:23`
- Flutter **3.47.8**：`packages/flutter/lib/src/widgets/viewport.dart` 的 `export 'package:flutter/rendering.dart' show …` 列表**不含** `ScrollCacheExtent` → `Type 'ScrollCacheExtent' not found`。
- Flutter **3.50.0**：同一 export 的 show 列表已包含 `ScrollCacheExtent`（`src/widgets/viewport.dart:20`）→ 编译通过。
- 因此 `prism_ui` 自身声明的 `flutter: >=3.47.0` 属低报，真实最低可用版本约为 3.50.0。

复现实录（同一份代码）：

| 命令 | 结果 |
| --- | --- |
| `flutter(3.47.8) build bundle --debug` | 失败：`route_motion_hold.dart:188/206/207`、`prism_list.dart:191` `Type 'ScrollCacheExtent' not found`，EXIT=1 |
| `flutter-3.50.0 build bundle --debug` | 成功，重建 `build/flutter_assets/kernel_blob.bin`（约 81.8 MB），EXIT=0 |

### 1.2 Gradle / AGP / Kotlin / Java 版本过低（Android 打包失败）

任务书原定 `gradle-8.14.7-bin`，实测**不足**：Flutter 3.50 的 `DependencyVersionChecker.kt` 要求

| 项 | Flutter 3.50 要求（error / warn） | 项目原值 | 本次改为 |
| --- | --- | --- | --- |
| Gradle | ≥ 9.3.1 / 9.5.0 | 8.12 | **9.5.0-all** |
| AGP | ≥ 9.1.1 / 9.3.1 | 8.9.1 | **9.3.1** |
| Kotlin Gradle Plugin | ≥ 2.4.10 / 2.4.20 | 2.1.0 | **2.4.20** |
| Java（构建 JVM） | ≥ 17 | JDK 21（已满足） | JDK 21 |
| `compileOptions` / `jvmTarget` | 17 | 11 | **17** |

上述目标值即 Flutter 3.50 自带模板默认值（`flutter_tools/lib/src/android/gradle_utils.dart`: `templateDefaultGradleVersion = '9.5.0'`、`templateAndroidGradlePluginVersion = '9.3.1'`、`templateKotlinGradlePluginVersion = '2.4.20'`），且本机 `GRADLE_USER_HOME=E:\hu\toolchain\gradle-home` 已缓存 `gradle-9.5.0-all` 与对应插件产物，离线/弱网也可构建。

第一次以 8.14.7 构建的原始报错：
> `Error: Your project's Gradle version (8.14.7) is lower than Flutter's minimum supported version of 9.3.1.`

---

## 2. 本次改动（仅依赖/工具链/Gradle 配置，未改页面代码）

| 文件 | 改动 |
| --- | --- |
| `pubspec.yaml` | `environment.flutter`: `'>=3.47.0'` → `'>=3.50.0'`；`sdk: ^3.13.0`、`prism_ui: ^0.1.3`、`flutter_localizations` 保持不变 |
| `pubspec.lock` | 由 Flutter 3.50 `pub get` 重新生成，保留；`sdks.flutter: ">=3.50.0"`，`prism_ui` 仍为 hosted 0.1.3 |
| `android/gradle/wrapper/gradle-wrapper.properties:5` | `gradle-8.12-all.zip` → `gradle-9.5.0-all.zip`（任务书的 8.14.7 不满足 Flutter 3.50，见 §1.2） |
| `android/settings.gradle.kts` | AGP `8.9.1` → `9.3.1`；Kotlin `2.1.0` → `2.4.20` |
| `android/app/build.gradle.kts` | `compileOptions` 11 → 17；`kotlinOptions.jvmTarget` 改为 `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }` |
| `android/gradle.properties` | 行尾恢复为原始 **CRLF**；保留 migrator 加入的 `android.builtInKotlin=false` 与 `android.newDsl=false` |
| 本文 | 新增 `docs/prism_toolchain_fix.md` |

未新增 `third_party/`、未使用 `dependency_overrides` / path 依赖；未改 `lib/pages/**`、`lib/widgets/**` 页面代码；未改机器 PATH/env。

---

## 3. 验证结果（全部使用 Flutter 3.50.0 绝对路径）

```
E:\hu\toolchain\flutter-3.50.0\bin\flutter.bat pub get
  → Got dependencies!  EXIT=0

E:\hu\toolchain\flutter-3.50.0\bin\flutter.bat build bundle --debug
  → EXIT=0，kernel_blob.bin 生成

E:\hu\toolchain\flutter-3.50.0\bin\flutter.bat build apk --debug
  → 首次尝试：Flutter 引擎 aar 从 storage.flutter-io.cn 拉取时 HTTP 522
  → Flutter 自动重试 #1 后成功：√ Built build\app\outputs\flutter-apk\app-debug.apk，EXIT=0
  → 产物：build/app/outputs/flutter-apk/app-debug.apk（约 307 MB，另含 .sha1）
```

补充：`flutter-3.50.0 analyze` **0 error / 18 info**；info 均为 3.50 对 `package:flutter/material.dart` 的 `deprecated_member_use` 提示（涉及 `theme.dart`、`app_dock.dart`、`category_style.dart`、`legacy_material_bridge.dart` 等尚未清理的兼容文件），待 t8 删除兼容桥与旧 `buildTheme` 后自然减少。

---

## 4. 状态与后续

- 已解除：prism_ui Dart kernel 编译阻断、Android Gradle 版本阻断。
- 待 t8 处理：删除 `legacy_material_bridge.dart` / `app_dock.dart` / 旧 `buildTheme`，清理残留 material import，CI 与本机工具链对齐（CI 已切 3.50.0）。
- 未验证：iOS 构建（Windows 环境无法执行）；真机交互回归由 t6 负责。
- 注意：不要再把 Gradle wrapper 回退到 8.x；Flutter 3.50 的硬性下限是 9.3.1，推荐 9.5.0。
