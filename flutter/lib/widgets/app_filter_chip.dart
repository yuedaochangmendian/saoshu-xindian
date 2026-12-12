import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

/// 筛选按钮随字体增高，不把文本锁在 Prism Chip 的 36dp 高度内。
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    this.selected,
    this.onPressed,
    this.onDeleted,
  }) : assert((onPressed == null) != (onDeleted == null));

  final String label;
  final bool? selected;
  final VoidCallback? onPressed;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final active = selected == true;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        hint: onDeleted == null ? null : '移除此筛选',
        child: p.PressSurface(
          fill: active
              ? scheme.primaryContainer
              : p.SurfaceLevel.card.colorOf(scheme),
          shape: p.AppShape.full,
          minimum: const BoxConstraints(minWidth: 48, minHeight: 40),
          tapTarget: const Size.square(48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          onPressed: onDeleted ?? onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              if (active)
                p.GlyphIcon(
                  p.Glyphs.check,
                  size: 16,
                  color: scheme.onPrimaryContainer,
                ),
              Flexible(
                child: Text(
                  label,
                  style: p.AppTextStyle.subheadline
                      .of(context, emphasized: active)
                      .copyWith(
                        color: active
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                ),
              ),
              if (onDeleted != null)
                p.GlyphIcon(
                  p.Glyphs.close,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
