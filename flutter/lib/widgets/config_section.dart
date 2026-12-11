import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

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
        p.InfoHeader(info: p.Info(label: label, glyph: glyph)),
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
/// 整行可点（onTap 为空时 inert），与 FlClash `ListItem` 语义一致。
class ConfigRow extends StatelessWidget {
  const ConfigRow({
    super.key,
    this.glyph,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.enabled = true,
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
      trailing: const p.GlyphIcon(p.Glyphs.chevronForward, size: 18),
    );
  }

  final p.Glyph? glyph;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return p.DecorationListItem(
      onPressed: enabled ? onTap : null,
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
