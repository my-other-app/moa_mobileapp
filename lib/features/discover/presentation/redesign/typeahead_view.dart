// Search while typing (Figma X2 "Search — typing", 522:19612 / dark
// 522:19748): the focused field with Cancel, suggestions with the typed part
// in bold, TOP EVENTS rows and CLUBS rows.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// The field and "Cancel" (12 apart).
class TypeaheadSearchRow extends StatelessWidget {
  const TypeaheadSearchRow({super.key, required this.search, required this.onCancel, this.cancelKey});

  final Widget search;
  final VoidCallback onCancel;
  final Key? cancelKey;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return SizedBox(
      height: 42,
      child: Row(children: [
        Expanded(child: search),
        const SizedBox(width: MoaSpace.s12),
        Semantics(
          button: true,
          label: 'Cancel',
          excludeSemantics: true,
          child: GestureDetector(
            key: cancelKey,
            behavior: HitTestBehavior.opaque,
            onTap: onCancel,
            child: SizedBox(
              height: 42,
              child: Center(child: Text('Cancel', style: MoaType.chipLabel.copyWith(color: c.ink))),
            ),
          ),
        ),
      ]),
    );
  }
}

/// [text] with every case-blind match of [query] in bold (700).
TextSpan boldMatches(String text, String query, TextStyle style) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return TextSpan(text: text, style: style);
  final bold = style.copyWith(
      fontWeight: FontWeight.w700,
      fontVariations: [
        for (final v in style.fontVariations ?? const <FontVariation>[])
          if (v.axis != 'wght') v,
        const FontVariation('wght', 700),
      ]);
  final lower = text.toLowerCase();
  final spans = <TextSpan>[];
  var at = 0;
  while (true) {
    final i = lower.indexOf(q, at);
    if (i < 0) break;
    if (i > at) spans.add(TextSpan(text: text.substring(at, i)));
    spans.add(TextSpan(text: text.substring(i, i + q.length), style: bold));
    at = i + q.length;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
  return TextSpan(style: style, children: spans);
}

/// One 47 px suggestion: search icon, the words (typed part bold), what it
/// is ("14 events", "Club", "Event"), and ↗.
class TypeaheadSuggestion extends StatelessWidget {
  const TypeaheadSuggestion({
    super.key,
    required this.text,
    required this.query,
    required this.kind,
    required this.onTap,
  });

  final String text;
  final String query;
  final String? kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      label: kind == null ? text : '$text, $kind',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 47,
          child: Row(children: [
            MoaIcon(MoaIcons.search, size: 18, color: c.muted),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Text.rich(boldMatches(text, query, MoaType.fieldValue.copyWith(color: c.ink, height: 23 / 15)),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (kind != null) ...[
              const SizedBox(width: MoaSpace.s12),
              Text(kind!, style: MoaType.postByline.copyWith(color: c.muted)),
            ],
            const SizedBox(width: MoaSpace.s12),
            MoaIcon(MoaIcons.arrowUpRight, size: 16, color: c.muted),
          ]),
        ),
      ),
    );
  }
}
