import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

/// 禁用行的 chevron 按 FlClash 以 38% 淡显（文字保持原色）。
class _Chevron extends StatelessWidget {
  const _Chevron({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return p.GlyphIcon(
      p.Glyphs.chevronForward,
      color: enabled ? null : context.colorScheme.onSurface.opacity38,
    );
  }
}

/// FlClash 式配置页布局组件（对照 FlClash `lib/ui/list_item.dart` +
/// `views/theme.dart` 的 InfoHeader + 分组行模式，用 prism 0.1.3 等价实现）。
///
/// 结构：`InfoHeader`（图标 + 小节标题）→ 一组 `DecorationListItem`
/// （首/中/尾圆角由 `ItemPositionProvider` 决定，行间自动画 iOS 分组分隔线）。
class ConfigSection extends StatelessWidget {
  const ConfigSection({
    super.key,
    required this.label,
    this.glyph,
    required this.rows,
    this.footer,
  });

  final String label;
  final p.Glyph? glyph;

  /// 每个元素是一行；多行小组件（如 _BackupRows）自行包 Column。
  final List<Widget> rows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        p.InfoHeader(
          info: p.Info(label: label, glyph: glyph),
        ),
        for (var i = 0; i < rows.length; i++)
          p.ItemPositionProvider(
            position: p.ItemPosition.get(i, rows.length),
            child: rows[i],
          ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DefaultTextStyle.merge(
              style: p.AppTextStyle.caption2
                  .of(context)
                  .copyWith(color: scheme.onSurfaceVariant, height: 1.45),
              child: footer!,
            ),
          ),
      ],
    );
  }
}

/// 一行配置项：leading 图标 + 标题/副标题 + trailing（开关/箭头/值）。
/// 对齐 FlClash `ListItem`：chevron 行收 6dp 尾距、禁用行 chevron 38% 淡显、
/// 选项行用 `PopupAnchor` 从行尾值弹出 iOS 式菜单（不再整屏对话框）。
class ConfigRow extends StatelessWidget {
  const ConfigRow({
    super.key,
    this.glyph,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.trailingInset = 0,
  });

  /// 开关行：整行点击即切换。
  factory ConfigRow.toggle({
    Key? key,
    p.Glyph? glyph,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return ConfigRow(
      key: key,
      glyph: glyph,
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: onChanged == null ? null : () => onChanged(!value),
      enabled: onChanged != null,
      trailing: p.Switch(value: value, onChanged: onChanged),
    );
  }

  /// 跳转行：尾部 chevron，点击进入子页/弹层。
  factory ConfigRow.open({
    Key? key,
    p.Glyph? glyph,
    required String title,
    String? subtitle,
    required VoidCallback? onTap,
  }) {
    return ConfigRow(
      key: key,
      glyph: glyph,
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      enabled: onTap != null,
      onTap: onTap,
      trailingInset: chevronInset,
      trailing: _Chevron(enabled: onTap != null),
    );
  }

  /// 选项行：行尾当前值按钮，点击从值处弹出单选菜单（FlClash ListItem.options）。
  static Widget options<T>({
    Key? key,
    p.Glyph? glyph,
    required String title,
    String? subtitle,
    required List<T> options,
    required T value,
    required String Function(T value) labelOf,
    required ValueChanged<T> onChanged,
  }) {
    return Builder(
      builder: (context) {
        p.PopupOpen? openMenu;
        return ConfigRow(
          key: key,
          glyph: glyph,
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          onTap: () => openMenu?.call(),
          trailingInset: _optionsEndInset,
          trailing: p.PopupAnchor(
            targetBuilder: (open) {
              openMenu = open;
              return p.TextButton(
                onPressed: open,
                style: p.ButtonStyle.from(
                  foregroundColor: context.colorScheme.onSurfaceVariant,
                  textStyle: context.listTitleStyle,
                ),
                child: Text(labelOf(value)),
              );
            },
            popupBuilder: (_) => p.PopupMenu(
              items: [
                for (final option in options)
                  p.PopupMenuItem(
                    label: labelOf(option),
                    checked: option == value,
                    onPressed: () => onChanged(option),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// chevron 笔画距盒边 6.7，收 6dp 让笔画与其它行的文字边对齐（FlClash 同款）。
  static const chevronInset = 6.0;
  static const _optionsEndInset = 8.0 + 5.7;

  final p.Glyph? glyph;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;
  final double trailingInset;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return p.DecorationListItem(
      onPressed: enabled ? onTap : null,
      contentPadding: EdgeInsetsDirectional.only(
        start: 16,
        end: (trailing == null ? 16 : 20) - trailingInset,
      ),
      leading: glyph == null
          ? null
          : p.GlyphIcon(glyph!, size: 20, color: scheme.primary),
      title: DefaultTextStyle.merge(
        style: p.AppTextStyle.subheadline
            .of(context)
            .copyWith(color: scheme.onSurface),
        child: title,
      ),
      subtitle: subtitle == null
          ? null
          : DefaultTextStyle.merge(
              style: p.AppTextStyle.caption2
                  .of(context)
                  .copyWith(color: scheme.onSurfaceVariant),
              child: subtitle!,
            ),
      trailing: trailing,
    );
  }
}
