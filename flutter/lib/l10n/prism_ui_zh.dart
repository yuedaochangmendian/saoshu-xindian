import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart' as p;

/// `prism_ui` 组件自带的少量文案（关闭/取消/搜索/清空/更多…）的中文实现。
///
/// 组件通过 `UiLocalizations.of(context)` 读取这些字符串；没有注册 delegate 会
/// 在运行时 assert。这里只提供文案，无任何业务逻辑。
class ZhUiLocalizations implements p.UiLocalizations {
  const ZhUiLocalizations();

  /// 注册到 `PrismApp.localizationsDelegates`。
  static const LocalizationsDelegate<p.UiLocalizations> delegate =
      _ZhUiLocalizationsDelegate();

  @override
  String get back => '返回';

  @override
  String get cancel => '取消';

  @override
  String get clearSearch => '清空搜索';

  @override
  String get close => '关闭';

  @override
  String get copy => '复制';

  @override
  String get cut => '剪切';

  @override
  String get dialog => '对话框';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get more => '更多';

  @override
  String get noSearchResults => '没有搜索结果';

  @override
  String get paste => '粘贴';

  @override
  String get reset => '重置';

  @override
  String get select => '选择';

  @override
  String get search => '搜索';

  @override
  String get selectAll => '全选';

  @override
  String get showLess => '收起';

  @override
  String get showMore => '展开';

  @override
  String get showPassword => '显示密码';

  @override
  String get sort => '排序';

  @override
  String get submit => '提交';
}

class _ZhUiLocalizationsDelegate
    extends LocalizationsDelegate<p.UiLocalizations> {
  const _ZhUiLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'zh' || locale.languageCode == 'en';

  @override
  Future<p.UiLocalizations> load(Locale locale) =>
      SynchronousFuture<p.UiLocalizations>(const ZhUiLocalizations());

  @override
  bool shouldReload(covariant LocalizationsDelegate<p.UiLocalizations> old) =>
      false;
}
