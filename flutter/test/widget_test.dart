import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart' as p;
import 'package:saoshu_xindian/app.dart';
import 'package:saoshu_xindian/data/database.dart';
import 'package:saoshu_xindian/main.dart';
import 'package:saoshu_xindian/pages/browse_page.dart';
import 'package:saoshu_xindian/pages/home_page.dart';
import 'package:saoshu_xindian/pages/reader_page.dart';
import 'package:saoshu_xindian/pages/search_page.dart';
import 'package:saoshu_xindian/pages/settings_page.dart';
import 'package:saoshu_xindian/pages/tieba/forum_page.dart';
import 'package:saoshu_xindian/pages/tieba/user_page.dart';
import 'package:saoshu_xindian/theme.dart';
import 'package:saoshu_xindian/widgets/app_filter_chip.dart';
import 'package:saoshu_xindian/widgets/app_glyphs.dart';
import 'package:saoshu_xindian/widgets/category_style.dart';
import 'package:saoshu_xindian/widgets/prism_app_bar.dart';
import 'package:saoshu_xindian/widgets/prism_navigation_dock.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

const _categoryNames = ['扫书', '排雷', '书评', '推书', '求书', '讨论'];
const _title = '书库布局测试正文';
const _sources = '布局测试来源';
const _sqflite = MethodChannel('com.tekartik.sqflite');
const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _system = MethodChannel('app/system');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory support;
  late List<List<Object?>> categoryQueries;

  setUpAll(() {
    databaseFactory = databaseFactorySqflitePlugin;
    support = Directory.systemTemp.createTempSync('saoshu-layout-test-');
    // 只模拟 sqflite 的平台返回；布局测试不解压随包库，也不接触真实数据。
    File('${support.path}/saoshu.db').writeAsBytesSync(Uint8List(65537));
  });

  tearDownAll(() => support.deleteSync(recursive: true));

  setUp(() {
    categoryQueries = [];
    SharedPreferences.setMockInitialValues({
      'db_asset_version': AppDatabase.dbAssetVersion,
      'launcher_icon': 'book',
    });
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      _pathProvider,
      (_) async => support.path,
    );
    messenger.setMockMethodCallHandler(
      _system,
      (call) async => call.method == 'appVersion' ? {'version': 'test'} : null,
    );
    messenger.setMockMethodCallHandler(_sqflite, (call) async {
      switch (call.method) {
        case 'openDatabase':
          return {'id': 1};
        case 'execute':
        case 'closeDatabase':
          return null;
        case 'query':
          final sql = call.arguments['sql'] as String;
          if (sql.contains('GROUP BY category')) {
            return [
              for (final name in _categoryNames) {'category': name, 'c': 40},
            ];
          }
          if (sql.contains('GROUP BY forum')) {
            return [
              {'forum': _sources, 'c': 40},
            ];
          }
          if (sql.contains('sqlite_master') || sql.contains('count(*)')) {
            return [
              {'c': 40},
            ];
          }
          if (sql.contains('FROM user_notes')) {
            return [
              for (var id = 1; id <= 3; id++)
                {
                  'id': id,
                  'title': '简记 $id',
                  'content': '内容 $id',
                  'pinned': 0,
                  'updated_at': '2026-12-12',
                },
            ];
          }
          if (sql.startsWith('SELECT * FROM documents WHERE category=?')) {
            categoryQueries.add(
              List<Object?>.of(call.arguments['arguments'] as List),
            );
            return [for (var id = 1; id <= 12; id++) _document(id)];
          }
          if (sql.startsWith('SELECT * FROM documents WHERE id=?')) {
            return [_document(1)];
          }
          return [];
        default:
          throw UnsupportedError('Unexpected sqflite call: ${call.method}');
      }
    });
  });

  tearDown(() async {
    await AppDatabase.instance.close();
  });

  for (final (width, scale, brightness) in [
    (393.0, 1.0, Brightness.light),
    (360.0, 1.3, Brightness.light),
    (320.0, 2.0, Brightness.dark),
  ]) {
    testWidgets(
      'home, books, collection and settings fit at $width / $scale / $brightness',
      (tester) async {
        await _pumpApp(
          tester,
          width: width,
          scale: scale,
          brightness: brightness,
        );
        final home = find.byType(HomePage);
        final categories = find.descendant(
          of: home,
          matching: find.text('板块直达'),
        );
        final firstTile = find.ancestor(
          of: find.text('扫书'),
          matching: find.byType(p.PressSurface),
        );
        expect(
          tester.getTopLeft(firstTile).dy -
              tester.getBottomRight(categories).dy,
          closeTo(8, 0.1),
        );
        final action = find.descendant(of: home, matching: find.text('收藏与简记'));
        await tester.scrollUntilVisible(
          action,
          150,
          scrollable: find.descendant(
            of: home,
            matching: find.byType(Scrollable),
          ),
        );
        final actionText = tester.renderObject<RenderParagraph>(action);
        expect(actionText.didExceedMaxLines, isFalse);
        if (scale == 1.0) {
          expect(actionText.size.height, lessThan(24));
        }
        expect(tester.takeException(), isNull);

        _scope(tester).tabIndex.value = 1;
        await _settle(tester);
        final browse = find.byType(BrowseSection);
        final bounds = tester.getRect(browse);
        for (final label in ['不限', '近 30 天', '近 3 个月', '近 1 年']) {
          final text = find.descendant(of: browse, matching: find.text(label));
          final chip = find.ancestor(
            of: text,
            matching: find.byType(AppFilterChip),
          );
          final rect = tester.getRect(chip);
          expect(
            tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
            isFalse,
          );
          expect(rect.left, greaterThanOrEqualTo(bounds.left - 0.01));
          expect(rect.right, lessThanOrEqualTo(bounds.right + 0.01));
          expect(rect.size.shortestSide, greaterThanOrEqualTo(40));
          expect(chip.hitTestable(), findsOneWidget);
        }
        expect(tester.takeException(), isNull);

        _scope(tester).tabIndex.value = 3;
        await _settle(tester);
        expect(find.text('新建简记'), findsOneWidget);
        expect(tester.takeException(), isNull);

        _scope(tester).tabIndex.value = 4;
        await _settle(tester);
        final settings = find.byType(SettingsPage);
        final anchor = find.text('从本地导入');
        await tester.scrollUntilVisible(
          anchor,
          150,
          scrollable: find.descendant(
            of: settings,
            matching: find.byType(Scrollable),
          ),
        );
        expect(anchor, findsOneWidget);
        // 四个图标选择面：只显示图标（无标题、无灰底），仅选中项描边不透明。
        final iconSurfaces = tester
            .widgetList<p.PressSurface>(
              find.descendant(
                of: settings,
                matching: find.byType(p.PressSurface),
              ),
            )
            .where((w) => w.padding == const EdgeInsets.all(3));
        expect(iconSurfaces, hasLength(4));
        expect(iconSurfaces.where((w) => w.side.color.a > 0), hasLength(1));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets('default theme is vivid deep-sea blue', (tester) async {
    await _pumpApp(tester);
    final scope = _scope(tester);
    expect(scope.themeId, 'tieba_blue');
    expect(themeStyleOf(scope.themeId), p.ColorStyle.vivid);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('search, forum and reader content clears the floating app bar', (
    tester,
  ) async {
    await _pumpApp(tester, width: 320, scale: 2, brightness: Brightness.dark);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    _push(tester, const SearchPage());
    await _settle(tester);
    _expectBelowBar(
      tester,
      find.widgetWithText(PrismPageBar, '搜索'),
      find.byType(p.SearchField),
    );
    expect(
      tester
          .getTopLeft(
            find.descendant(
              of: find.byType(SearchPage),
              matching: find.text('网络'),
            ),
          )
          .dy,
      lessThan(tester.view.physicalSize.height / tester.view.devicePixelRatio),
    );
    expect(tester.takeException(), isNull);
    _pop(tester);
    tester.view.resetViewInsets();
    await _settle(tester);

    _scope(tester).tabIndex.value = 2;
    await _settle(tester);
    final forumBar = find.ancestor(
      of: find.descendant(
        of: find.byType(TiebaForumPage),
        matching: find.text('yy小说吧'),
      ),
      matching: find.byType(PrismPageBar),
    );
    _expectBelowBar(tester, forumBar, find.text('点进主题即可完整浏览（含楼中楼与图片）'));
    expect(find.byType(TiebaForumPage), findsOneWidget);
    expect(tester.takeException(), isNull);

    _push(tester, const ReaderPage(documentId: 1));
    await _settle(tester);
    _expectBelowBar(
      tester,
      find.widgetWithText(PrismPageBar, '正文详情'),
      find.descendant(of: find.byType(ReaderPage), matching: find.text(_title)),
    );
    expect(find.byTooltip('复制正文'), findsOneWidget);
    expect(tester.takeException(), isNull);
    _pop(tester);
    await _settle(tester);

    _push(tester, const TiebaUserPage(uid: 0, portrait: '', name: '布局测试用户'));
    await _settle(tester);
    _expectBelowBar(
      tester,
      find.widgetWithText(PrismPageBar, '布局测试用户'),
      find.text('无 uid'),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('date filters stay actionable and announce selection', (
    tester,
  ) async {
    await _pumpApp(tester);
    _scope(tester).tabIndex.value = 1;
    await _settle(tester);
    final dates = find.widgetWithText(AppFilterChip, '近 3 个月');
    final data = tester.getSemantics(dates).getSemanticsData();
    expect(data.label, '近 3 个月');
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(data.flagsCollection.isSelected, Tristate.isFalse);
    await tester.tap(dates);
    await _settle(tester);
    expect(categoryQueries.last[3], isNotNull);
    expect(
      tester.getSemantics(dates.first).flagsCollection.isSelected,
      Tristate.isTrue,
    );
    expect(find.text('重置'), findsOneWidget);
    await tester.tap(find.text('重置'));
    await _settle(tester);
    expect(categoryQueries.last[3], isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, semanticsEnabled: true);

  testWidgets('notes reorder by drag in sort mode and persist order', (
    tester,
  ) async {
    await _pumpApp(tester);
    _scope(tester).tabIndex.value = 3;
    await _settle(tester);
    expect(find.text('简记 1'), findsOneWidget);
    // 进入排序模式（FlClash sortModeAction 同款顶栏开关）。
    await tester.tap(find.byTooltip('排序简记'));
    await _settle(tester);
    expect(find.byTooltip('完成排序'), findsOneWidget);
    final first = tester.getCenter(find.text('简记 1'));
    // 长按第一行向下拖过两行（每行约 76dp），落到末尾。
    final gesture = await tester.startGesture(first);
    await tester.pump(const Duration(milliseconds: 600));
    for (var i = 1; i <= 8; i++) {
      await gesture.moveTo(first + Offset(0, 20.0 * i));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await gesture.up();
    await _settle(tester);
    final prefs = _scope(tester).prefs;
    expect(prefs.getStringList('note_order'), ['2', '3', '1']);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'reduced motion hides and restores the dock immediately, bar tabs stay',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpApp(tester);
      final scope = _scope(tester);
      scope.tabIndex.value = 1;
      await _settle(tester);
      final dock = find.byType(NavigationDock);
      // 分类浏览/名词解释已升到顶栏，不再随滑动隐藏。
      final tab = find.text('分类浏览');
      final date = find.text('近 3 个月');
      final originalDateTop = tester.getTopLeft(date).dy;
      final dockTop = tester.getTopLeft(dock).dy;
      expect(tab, findsOneWidget);
      scope.dockHidden.value = true;
      await tester.pump();
      expect(tab, findsOneWidget);
      expect(tester.getTopLeft(date).dy, originalDateTop);
      expect(tester.getTopLeft(dock).dy, greaterThan(dockTop));
      scope.dockHidden.value = false;
      await tester.pump();
      expect(tab, findsOneWidget);
      expect(tester.getTopLeft(date).dy, originalDateTop);
      expect(tester.getTopLeft(dock).dy, dockTop);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('category glyph outlines are drawable', () {
    for (final glyph in [
      AppGlyphs.bookOpen,
      AppGlyphs.question,
      AppGlyphs.cloudUpload,
      AppGlyphs.restore,
      AppGlyphs.refresh,
    ]) {
      final outline = glyph.shapes.first.path;
      expect(outline.getBounds().width, greaterThan(7));
      expect(outline.getBounds().height, greaterThan(8));
      expect(outline.computeMetrics().first.length, greaterThan(12));
    }
  });

  test(
    'category text and filter colors meet 4.5:1 in light and dark themes',
    () {
      for (final style in categoryStyles.values) {
        expect(
          _contrast(style.onContainer, style.container),
          greaterThanOrEqualTo(4.5),
        );
      }
      for (final theme in appThemes) {
        for (final brightness in Brightness.values) {
          for (final style in appColorStyles) {
            final scheme = buildPrismTheme(
              theme.id,
              brightness,
              styleOverride: style,
            ).colorScheme;
            final variant = '${theme.id} / $brightness / $style';
            expect(
              _contrast(scheme.onPrimaryContainer, scheme.primaryContainer),
              greaterThanOrEqualTo(4.5),
              reason: variant,
            );
            expect(
              _contrast(scheme.onSurface, p.SurfaceLevel.card.colorOf(scheme)),
              greaterThanOrEqualTo(4.5),
              reason: variant,
            );
            expect(
              _contrast(
                scheme.onSurfaceVariant,
                p.SurfaceLevel.card.colorOf(scheme),
              ),
              greaterThanOrEqualTo(4.5),
              reason: variant,
            );
          }
        }
      }
    },
  );
}

Map<String, Object?> _document(int id) => {
  'id': id,
  'title': id == 1 ? _title : '布局测试记录 $id',
  'author': '测试作者',
  'category': '扫书',
  'forum': _sources,
  'published_at': '2026-12-12',
  'source_url': 'https://tieba.baidu.com/p/1',
  'content': '用于检查标题、按钮和正文在大字体下的布局。',
};

Future<void> _pumpApp(
  WidgetTester tester, {
  double width = 393,
  double scale = 1,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  tester.view.padding = const FakeViewPadding(top: 40, bottom: 24);
  tester.view.viewPadding = tester.view.padding;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(SaoshuApp(prefs: prefs));
  await _settle(tester);
}

// Avoid an unbounded pumpAndSettle while the offline forum shows its spinner.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

AppScope _scope(WidgetTester tester) =>
    AppScope.of(tester.element(find.byType(HomeShell)));

NavigatorState _navigator(WidgetTester tester) =>
    tester.state(find.byType(Navigator).first);

void _push(WidgetTester tester, Widget page) =>
    _navigator(tester).push(p.CardPageRoute<void>(builder: (_) => page));

void _pop(WidgetTester tester) => _navigator(tester).pop();

void _expectBelowBar(WidgetTester tester, Finder bar, Finder child) {
  expect(
    tester.getTopLeft(child).dy,
    greaterThanOrEqualTo(tester.getBottomRight(bar).dy + 4),
  );
}

double _contrast(Color fg, Color bg) {
  final a = Color.alphaBlend(fg, bg).computeLuminance();
  final b = bg.computeLuminance();
  return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}
