# Prism UI 迁移最终验证报告（t6）

- 日期：2026-12-11（Asia/Hong_Kong）
- 仓库：`E:\hu\work\app`（Flutter 工程 `E:\hu\work\app\flutter`）
- 统一工具链：`E:\hu\toolchain\flutter-3.50.0\bin\flutter.bat`（Flutter 3.50.0 / Dart 3.14.0）
- 验证范围：t3（骨架/主题）、t4（主页面组）、t5（贴吧页面组）、t8（W7 清理/GPL）、t9（prism_refresh）、t10（编译阻断/Gradle 工具链）的最终交付
- 约束：本任务只做验证与出报告，**未修改任何业务代码、未发布、未 dispatch Release**

---

## 1. 结论摘要

| 验证项 | 结果 | 说明 |
| --- | --- | --- |
| `flutter --version` | ✅ 通过 | Flutter 3.50.0 stable / Dart 3.14.0，与任务指定工具链一致 |
| `flutter pub get`（依赖解析） | ✅ 通过（EXIT=0） | `prism_ui 0.1.3` 仍为 pub.dev hosted；`sdks.flutter >=3.50.0` |
| `flutter analyze`（CI 等价 `--no-fatal-infos`） | ✅ 通过（EXIT=0） | 0 error / 0 warning / 15 info |
| `flutter analyze`（原始，无 flag） | ⚠️ EXIT=1 | 仅因 15 条 info 被默认视为 fatal（无 error/warning）；CI 用 `--no-fatal-infos` 不受影响 |
| `flutter test` | ✅ 通过（EXIT=0） | 1/1 通过；**但仅为 placeholder 用例**（见 §2.4） |
| `flutter build apk --release` | ✅ 通过（EXIT=0） | `app-release.apk` 177.3 MB，Gradle 98.3s |
| MethodChannel 静态回归 | ✅ 通过 | Dart 侧 7 个方法 ↔ Kotlin 侧 7 个分支，channel 名一致（见 §4） |
| 启动路径静态回归 | ✅ 通过 | 启动链无未解析引用（analyze 0 error 佐证，见 §5） |
| CI workflow 版本核对 | ✅ 一致 | flutter 3.50.0 / java 17 / release notes 3.50.0；工程 Gradle 9.5.0 · AGP 9.3.1 · KGP 2.4.20（见 §3） |
| W7 清理与 GPL 材料 | ✅ 到位 | 兼容桥/旧 dock 已删、11 处 material import 全为精确 show、LICENSE/NOTICE 齐全（见 §3.4） |

**总体判定：无阻断性失败，可实现构建产物；可进入真机交互回归。** 真机回归（§7）通过前不建议正式发布。`flutter analyze` 原始命令 EXIT=1、placeholder 测试、全仓 format 漂移属**非阻断观察项**，已在 §6 逐条列出。

---

## 2. 命令验证记录

所有命令均在 `E:\hu\work\app\flutter` 下用绝对路径 `E:\hu\toolchain\flutter-3.50.0\bin\flutter.bat` 执行。

### 2.1 工具链版本

```
Flutter 3.50.0 • channel stable
Framework • revision ab2912035e • 2026-11-09
Engine • revision 371f77202a • 2026-11-09
Tools • Dart 3.14.0 • DevTools 2.61.0
```

### 2.2 依赖解析 `flutter pub get`

```
Got dependencies!
24 packages have newer versions incompatible with dependency constraints.
EXIT=0
```

- `pubspec.lock`：`prism_ui` → `source: hosted`、`url: https://pub.dev`、`version: 0.1.3`、`sha256: 160540…0b69`；`sdks.flutter: ">=3.50.0"`、`sdks.dart: ">=3.13.0 <4.0.0"`。无 path/git/本地镜像污染。

### 2.3 静态分析 `flutter analyze`

| 命令 | 退出码 | 结果 |
| --- | --- | --- |
| `flutter analyze`（原始） | **1** | `15 issues found`，**全部为 info**，无 error / 无 warning。Flutter 默认把 info 视为 fatal，故退出 1 |
| `flutter analyze --no-fatal-infos`（CI 实际命令） | **0** | `15 issues found`，通过 |

15 条 info 明细（均为**既有/可接受**类型，非本次迁移引入的编译/类型错误）：

| 类别 | 条数 | 位置 | 说明 |
| --- | --- | --- | --- |
| `GlobalMaterialLocalizations` deprecated | 1 | `lib/main.dart:107` | Flutter 3.50 建议改用 `material_ui` 版，属 SDK 演进提示 |
| `GlobalCupertinoLocalizations` deprecated | 1 | `lib/main.dart:109` | 同上 |
| `package:flutter/material.dart` deprecated（精确 show 引入） | 11 | browse / collection / home / reader / settings / forum / photo_viewer / thread / user / tieba_login / category_style | t8 已把 material import 全部收窄为 `show Icons/Colors`，仅余 SDK 级 deprecation 提示 |
| `prefer_initializing_formals` | 2 | `lib/network/tieba_client.dart:259,260` | 既有代码风格提示，与迁移无关 |

> 判定：**0 error / 0 warning**，CI 门禁（`--no-fatal-infos`）通过。原始命令的 EXIT=1 是 Flutter 默认 info 即 fatal 的机制，不是代码缺陷。

### 2.4 单元测试 `flutter test`

```
00:00 +0: loading test/widget_test.dart
00:00 +0: placeholder
00:00 +1: All tests passed!
EXIT=0
```

⚠️ **重要缺口**：`test/widget_test.dart` 内容仅为 `expect(1 + 1, 2)` 的 placeholder，**没有任何 widget/交互/MethodChannel 测试**。因此“`flutter test` 通过”只能证明测试框架可运行，**不能**为本次 Prism UI 迁移提供行为回归保护。真机/模拟器人工回归（§7）是本次必需的验收手段；建议后续补最小 widget smoke test（见 §7 末尾）。

### 2.5 构建 `flutter build apk --release`

```
Running Gradle task 'assembleRelease'...   98.3s
√ Built build\app\outputs\flutter-apk\app-release.apk (177.3MB)
EXIT=0
```

产物核对（`build/app/outputs/flutter-apk/app-release.apk`）：

| 属性 | 值 |
| --- | --- |
| 文件大小 | 177 MB（`app-debug.apk` 293 MB 亦在，为 t10 产物） |
| SHA-256 | `0e8dfd43c84f265209bdfe9eebcb2aee33b0b4a3a9afeb685b43cc073780d507` |
| package / versionName / versionCode | `com.saoshu.xindian` / `4.10.3` / `120` |
| minSdk / targetSdk / compileSdk | `24` / `36` / `36` |
| 应用名 | 扫书新典 |
| native-code | arm64-v8a, armeabi-v7a, x86_64 |
| 签名 | **debug keystore**（`app/build.gradle.kts` release 用 `signingConfigs.debug`；CI 会另行 zipalign/apksigner 覆盖签名） |

构建期警告（**非阻断**，均未导致失败）：

1. `applies the Kotlin Gradle Plugin, which will cause build failures in future versions of Flutter` —— Flutter 对 `builtInKotlin` 迁移的未来提醒；当前 `android.builtInKotlin=false` 下构建正常（t10 决定）。
2. `源值 8 / 目标值 8 已过时`（3 个 Java 编译警告）—— 来自依赖模块的 javac 选项，非业务代码。
3. `Font asset "MaterialIcons-Regular.otf" was tree-shaken ... 99.7% reduction` —— 图标裁剪正常（仅少量 `Icons` 保留使用）。

### 2.6 格式检查（补充，只读）

```
dart format --output=none --set-exit-if-changed lib test
Formatted 35 files (15 changed)
```

- **未写入任何文件**（`--output=none`），`git status` 复核无新增改动。
- 15 个“会变化”文件含 `model`/`network`/`services` 等**迁移范围外**的既有文件，属历史格式漂移；t8/t9 仅格式化过各自改动文件。此项**不作为 t6 门禁**，记录备查。

---

## 3. 配置一致性核对

### 3.1 CI workflow（`.github/workflows/flutter-release.yml`，仓库根）

| 项 | CI 值 | 位置 | 本机/工程对应 | 一致 |
| --- | --- | --- | --- | --- |
| Flutter 版本 | `3.50.0`（channel stable） | L31 | 验证工具链 3.50.0 | ✅ |
| Java 版本 | `'17'`（temurin） | L26 | `app/build.gradle.kts` `VERSION_17` + `jvmTarget JVM_17` | ✅ |
| Release notes 文案 | “Flutter 3.50.0” | L144 | — | ✅ |
| Analyze 门禁 | `flutter analyze --no-fatal-infos` | — | 本机同命令 EXIT=0 | ✅ |

> 注：本机构建 JVM 为 JDK 21（t10 记录），CI 为 JDK 17；Flutter 3.50 要求 ≥17，两者均满足，`compileOptions/jvmTarget=17` 固定，产物 ABI 与 Java 目标一致。

### 3.2 Android 工具链（工程文件，CI 随 `flutter build` 继承）

| 项 | 配置值 | 文件 |
| --- | --- | --- |
| Gradle wrapper | `gradle-9.5.0-all.zip` | `android/gradle/wrapper/gradle-wrapper.properties` |
| AGP | `9.3.1` | `android/settings.gradle.kts` |
| Kotlin（KGP） | `2.4.20` | `android/settings.gradle.kts` |
| Java source/target | `17` | `android/app/build.gradle.kts` |
| builtInKotlin / newDsl | `false` / `false` | `android/gradle.properties`（保留 migrator 标记，CRLF） |

与 t10 记录的本机已验证配置（Flutter 3.50 模板默认：Gradle 9.5.0 / AGP 9.3.1 / KGP 2.4.20）完全一致。

### 3.3 依赖与 SDK 约束

- `pubspec.yaml`：`sdk: ^3.13.0`、`flutter: '>=3.50.0'`、`prism_ui: ^0.1.3`、`flutter_localizations`。
- 该版本约束与 t10 的结论一致（prism_ui 0.1.3 实际需 Flutter ≥3.50.0 才能编译，3.47.8 报 `ScrollCacheExtent` 未导出）。

### 3.4 W7 清理与 GPL 材料复核

- `lib/widgets/legacy_material_bridge.dart`、`lib/widgets/app_dock.dart`：**已不存在**。
- `lib` 内 `buildTheme`/`AppDock`/`LegacyMaterialBridge` 运行时代码引用：**无**（仅 `prism_dock.dart:9` 一处历史注释提及旧 `AppDock`）。
- `package:flutter/material.dart` 引用：**11 处，全部为精确 `show`**（`grep` 过滤非 `show` 结果为空）。
- 仓库根 `LICENSE`（35,149 B，GPL-3.0 全文）、`NOTICE`（2,025 B）**均存在**。
- `prism_ui` 保持 pub.dev hosted 0.1.3（未 vendor / 未 path 覆盖），与 t10 决策一致。

---

## 4. MethodChannel 静态回归

Dart 侧 `lib/services/system_bridge.dart`：`MethodChannel('app/system')`，7 个调用。原生侧 `android/app/src/main/kotlin/com/saoshu/saoshu_xindian/MainActivity.kt`：同一 channel `app/system`，`setMethodCallHandler` 7 个分支。逐个比对如下：

| Dart 方法 | Dart 调用点 | Kotlin 分支 | 结果 |
| --- | --- | --- | --- |
| `appVersion` | `home_page.dart:143`、`settings_page.dart:126,745` | `MainActivity.kt:45`（含 API<28 longVersionCode 兼容） | ✅ 名称/参数一致 |
| `openUrl` | `reader_page.dart:198`、`settings_page.dart:879`、`thread_page.dart:544`、`user_page.dart:150` | `MainActivity.kt:65` | ✅ |
| `saveToDownloads` | `backup_service.dart:65` | `MainActivity.kt:99`（API29+ MediaStore / API<29 运行时权限） | ✅ |
| `setLauncherIcon` | `settings_page.dart:1041` | `MainActivity.kt:74` | ✅ |
| `clearTiebaCookies` | `forum_page.dart:197,243` | `MainActivity.kt:185` | ✅ |
| `getTiebaCookies` | `tieba_login_page.dart:54` | `MainActivity.kt:200` | ✅ |
| `pickImageAndPinShortcut` | `settings_page.dart:1002` | `MainActivity.kt:214` | ✅ |

- **channel 名、方法名、参数键全部匹配，无遗漏分支。**
- `system_bridge.dart`、`MainActivity.kt` 在本次迁移中**未被修改**（`git status` 未列出二者为 modified），迁移未触及原生桥。
- **无法在主机侧验证的运行时行为**（权限回调、Activity result、Cookie 的 HttpOnly 读取、MediaStore 写入、快捷方式钉选）列入 §7 真机清单。

---

## 5. 启动路径静态回归

启动链（静态阅读）：

```
main()
 ├─ WidgetsFlutterBinding.ensureInitialized()
 ├─ AppPrefs().load()
 ├─ SecureStore.init(prefs)
 ├─ TiebaClient.ensureDevice(...)
 └─ runApp(SaoshuApp(prefs))
      └─ AppScope(...)                       // 主题/收藏/dock/震动/tab/browseJump 全局状态
           └─ p.PrismApp(
                theme/darkTheme: buildPrismTheme(themeId, brightness),  // 10 主题 × 明暗
                themeMode: p.ThemeMode.system,
                liquidGlass: p.LiquidGlassQuality.standard,
                localizationsDelegates: ZhUiLocalizations + Global{Material,Widgets,Cupertino},
                supportedLocales: [zh_CN, en_US],
                builder: p.ViewScope(size, isMobile),
                home: HomeShell(),
              )
                └─ HomeShell → p.Surface → Stack[
                     Positioned.fill(MediaQuery.removePadding → p.BottomInsetScope →
                        ValueListenableBuilder(tabIndex) → IndexedStack[HomePage, BooksPage, TiebaForumPage, CollectionPage, SettingsPage]),
                     Positioned(bottom:0) → AnimatedSlide(ValueListenableBuilder(dockHidden) → PrismDock(5 glyphs))
                   ]
```

- 主题：`buildPrismTheme`（`theme.dart`）用 `ColorScheme.fromSeed(seedColor, brightness, style: soft)`，10 套种子齐备；`themeId` 读取失败回退 `teal`。
- 本地化：`ZhUiLocalizations.delegate` + 全局代理齐备，`supportedLocales` 含 zh_CN。
- 全局状态：`AppScope` 的 `dockHidden/haptic/tabIndex/browseJump` 均在 `main.dart` 创建并在 `dispose` 释放。
- 未解析引用：无；`flutter analyze` 0 error 佐证静态链路完整。
- 结论：**启动路径静态一致**；实际首帧、主题持久化、冷启动 DB 加载需真机验证（§7 M1/M8）。

---

## 6. 失败项与非阻断观察

**阻断性失败：无。**

非阻断观察（须随发布记录，但均不阻止构建/真机回归）：

| 编号 | 项 | 现象 | 影响/处置 |
| --- | --- | --- | --- |
| V1 | 原始 `flutter analyze` 退出码 | EXIT=1（15 条 info 被默认视 fatal） | 无 error/warning；CI 用 `--no-fatal-infos` 通过。如需本地“零退出码”，可加该 flag 或消 deprecated 提示 |
| V2 | 测试覆盖 | `flutter test` 仅 placeholder | 迁移行为无自动化保护；**必须真机回归**，建议补 widget smoke test |
| V3 | 全仓 format 漂移 | 15 个文件（含迁移外文件）未格式化 | `--output=none` 未改文件；非 t6 门禁，另行统一格式 |
| V4 | 构建警告 | KGP 未来迁移提醒；“源/目标值 8 过时”3 条；图标 tree-shake | 非阻断；不影响当前产物 |
| V5 | Release APK 签名 | 本地产物用 debug keystore | 便于本地安装；正式分发由 CI 重新签名，勿直接分发本地产物 |

---

## 7. 待人工真机检查项（发布前必做）

> 本环境无 Android 真机/模拟器、无 iOS 构建条件，以下需由人工在设备上执行并回填结果。

### M1 冷启动 · 主题 · 本地化
- [ ] 冷启动无崩溃，首帧进入 `HomeShell`（首页），无白屏/闪退。
- [ ] 设置页切换 10 套主题（teal/ocean/amber/rose/violet/tieba_blue/pink/red/purple/black），杀进程重启后主题保持。
- [ ] 系统深/浅色切换时跟随（`ThemeMode.system`），`ColorStyle` 分组视觉符合预期：TiebaLite 五色 vivid、基础五色与高级黑 tinted。
- [ ] 语言为中文时 Prism 组件文案（`ZhUiLocalizations` 20 条）显示正确、无英文残留/溢出。

### M2 底部 Dock
- [ ] 5 个手绘 Glyph（首页/书库/网络/收藏/数据）**视觉可辨识、居中、对齐**（O1 视觉评审）。
- [ ] 5 个 tab 切换正确、`IndexedStack` 保活（切回状态不丢）。
- [ ] 书库页下滑自动隐藏 dock、上滑出现；切页后自动复位。
- [ ] **O2 已知**：设置页“点击震动”开关对 dock **无效**（`NavigationDock` 内部无条件 `selectionClick`）——确认符合预期并写入发布说明。

### M3 主页面组
- [ ] 首页快捷入口可直达 书库/分类浏览/网络/收藏/数据；`browseJump` 跳转分类正确、消费后清空。
- [ ] 书库分类浏览、名词解释（`__glossary__`）、搜索页结果与详情正常。
- [ ] 收藏与简记增删、`Favorites` 状态刷新。
- [ ] 数据页（设置）各入口可达。

### M4 阅读器
- [ ] 顶部栏为 `PrismScaffold` + `PrismPageBar` 固定顶栏（**R7 由 SliverAppBar floating/snap 改为固定**，确认可接受）。
- [ ] 返回按钮、正文滚动、字号/主题、底部安全区（`context.bottomInset` 不被 dock 遮挡或双留白）。
- [ ] 点击“原文链接”走 `SystemBridge.openUrl` 正常拉起浏览器。

### M5 设置页
- [ ] 主题选择持久化；震动开关持久化（值写入 `haptic_enabled`）。
- [ ] 折叠分组（`Card + ListRow + AnimatedSize` 取代 `ExpansionTile`，**R8**）展开/收起语义与触感可接受。
- [ ] 版本号读取（`appVersion`）显示 `4.10.3 (120)`。
- [ ] 切换桌面图标（`setLauncherIcon`）四个 alias 均生效。
- [ ] 自定义快捷方式（`pickImageAndPinShortcut`）：选择图片→钉桌面→取消/重入保护正常。
- [ ] 备份导出（`saveToDownloads`）：API≥29 走 MediaStore 落 `Download/扫书新典`；**API 24–28 需运行时存储权限**，授权后可写、拒绝有提示。
- [ ] WebDAV 备份/恢复、更新检查可用。

### M6 贴吧页面组
- [ ] 论坛列表下拉刷新：`PrismRefresh` 阈值触发、指示器显示/收起、刷新中忽略重复下拉；**Android（Clamping/Overscroll）与 iOS（Bouncing）两条路径**分别验证。
- [ ] 帖子列表/详情、楼中楼嵌套滚动（嵌套列表 `depth!=0` 不误触发全局刷新）、图片查看器、表情复制。
- [ ] 登录：WebView 登录后 `getTiebaCookies` 能取到 HttpOnly 的 BDUSS/STOKEN，登录态正确。
- [ ] 退出登录：`clearTiebaCookies` 后重进登录页不再“假已登录”。
- [ ] 4 个文件用 material `Icons` 提供的动作图标（prism Glyph 未覆盖）显示正常、无缺图。

### M7 权限 / 系统交互
- [ ] `saveToDownloads` 在 API<29 的权限请求弹窗、拒绝/同意两条路径正确（无静默失败）。
- [ ] `openUrl` 无可用浏览器时的异常被吞不崩溃。
- [ ] `pickImageAndPinShortcut` 的 Activity result 返回与取消处理正确。

### M8 安装 / 升级 / 数据
- [ ] `app-release.apk` 在 minSdk 24+ 设备安装成功；`targetSdk 36` 无兼容崩溃。
- [ ] 从旧版覆盖安装时注意**签名一致性**（本地 release 为 debug 签名，若旧版签名不同需先卸载；正式版以 CI 重签产物为准）。
- [ ] 升级后 `assets/saoshu.db.gz` 解压入库、`prefs`（主题/震动/收藏）、`SecureStore` 数据保留、`user_version` 校验通过。

### M9 CI 实跑（发布前）
- [ ] `workflow_dispatch` 实跑一次：`flutter analyze --no-fatal-infos` 通过、`flutter build apk --release` 产出。
- [ ] 核对 CI 签名步骤 `$ANDROID_HOME/build-tools/35.0.1` 在 runner 上存在可用（AGP 9.3.1 编译 SDK 36，建议确认 runner 的 build-tools 版本；本机该版本存在于 `E:\hu\toolchain\android-sdk\build-tools\35.0.1`）。
- [ ] 预发布 Release 的 APK 可安装、GPL `LICENSE`/`NOTICE` 随分发提供。

### M10 合规
- [ ] 分发物随附 `LICENSE`（GPL-3.0）与 `NOTICE`；如有 vendored 补丁，固定 commit 并随附说明。

### 后续建议（非本任务）
- 补 1 个最小 widget smoke test（如 `SaoshuApp` 首帧渲染、dock 5 项存在），避免长期依赖 placeholder。

---

## 8. 未执行 / 范围外

- 本环境**无 Android 真机/模拟器**，未做真机交互回归（§7 全部待人工）。
- **未做 iOS 构建**（Windows 环境不可执行）。
- **未 dispatch CI、未发布、未改业务代码**（仅新增本报告）。
- `flutter build apk --release` 已成功；无需回退到 debug 构建，故 §2.5 直接给出 release 结果。

---

## 附：关键证据索引

- 构建日志：`/tmp/t6_build_apk_release.log`（`EXIT=0`）
- 产物：`build/app/outputs/flutter-apk/app-release.apk`（177.3 MB，SHA-256 `0e8dfd43…0d507`）
- 前置报告：`docs/prism_ui_audit.md`、`docs/prism_migration_plan.md`、`docs/prism_cleanup_report.md`、`docs/prism_toolchain_fix.md`
- 本报告：`docs/prism_ui_verification.md`
