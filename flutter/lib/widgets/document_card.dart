import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart' as p;

import '../data/models.dart';
import 'category_style.dart';

/// 内容卡片：分类徽章 + 标题 + 预览 + 元信息（Prism 超椭圆卡片）。
///
/// 只替换外观：`onTap`、2 行标题 / 4 行预览截断、220 字预览截取均保持不变。
class DocumentCard extends StatelessWidget {
  final Document document;
  final VoidCallback onTap;

  const DocumentCard({super.key, required this.document, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final style = categoryStyleOf(document.category);
    final preview = document.content.length > 220
        ? document.content.substring(0, 220)
        : document.content;
    final meta = [
      if (document.forum.isNotEmpty) document.forum,
      if (document.date.isNotEmpty) document.date,
      if (document.author.isNotEmpty) document.author,
    ].join(' · ');
    return p.Card(
      onPressed: onTap,
      radius: p.AppCorner.lg,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              p.TonalChip(
                label: document.category,
                color: style.container,
                foregroundColor: style.onContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.AppTextStyle.caption2
                      .of(context)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            document.displayTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: p.AppTextStyle.callout
                .of(context, emphasized: true)
                .copyWith(color: scheme.onSurface),
          ),
          const SizedBox(height: 7),
          Text(
            preview,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: p.AppTextStyle.footnote
                .of(context)
                .copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
