import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as p;
import 'package:prism_ui/prism_ui.dart' as p;

/// 筛选按钮随字体增高，不把文本锁在 Prism Chip 的 36dp 高度内。
/// [dense] 用于书库筛选行：更小的字号/内边距/点击区，压缩纵向占用。
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    this.selected,
    this.onPressed,
    this.onDeleted,
    this.dense = false,
  }) : assert((onPressed == null) != (onDeleted == null));

  final String label;
  final bool? selected;
  final VoidCallback? onPressed;
  final VoidCallback? onDeleted;
  final bool dense;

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
          minimum: BoxConstraints(
            minWidth: dense ? 40 : 48,
            minHeight: dense ? 32 : 40,
          ),
          tapTarget: Size.square(dense ? 40 : 48),
          padding: EdgeInsets.symmetric(
            horizontal: dense ? 8 : 12,
            vertical: dense ? 3 : 6,
          ),
          onPressed: onDeleted ?? onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: dense ? 3 : 4,
            children: [
              if (active)
                p.GlyphIcon(
                  p.Glyphs.check,
                  size: dense ? 14 : 16,
                  color: scheme.onPrimaryContainer,
                ),
              Flexible(
                child: Text(
                  label,
                  style:
                      (dense
                              ? p.AppTextStyle.caption1
                              : p.AppTextStyle.subheadline)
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
                  size: dense ? 14 : 16,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
