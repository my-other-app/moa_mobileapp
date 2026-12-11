// Certificates (Figma T8 548:25495, dark 548:25698; empty T10 589:22845):
// a back bar, search, PINNED / ALL CERTIFICATES, the rows, a floating
// "SORT · NEWEST". Plain data in, so goldens draw it with Figma's copy.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:flutter/material.dart';

/// One certificate: its thumb, the event, "Club · Type", the date, a chevron.
class MoaCertificateRow extends StatelessWidget {
  const MoaCertificateRow({
    super.key,
    required this.thumb,
    required this.title,
    this.meta,
    this.date,
    this.onTap,
  });

  final Widget thumb;
  final String title;
  final String? meta;
  final String? date;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final small = MoaType.postByline.copyWith(color: c.muted, height: 20 / 13);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(MoaSpace.s12),
          decoration: BoxDecoration(
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.xl),
          ),
          child: Row(children: [
            Container(
              width: 72,
              height: 51,
              decoration: BoxDecoration(
                border: Border.all(color: c.line, strokeAlign: BorderSide.strokeAlignOutside),
                borderRadius: BorderRadius.circular(MoaRadius.sm),
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(MoaRadius.sm), child: thumb),
            ),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
                if (meta != null && meta!.isNotEmpty) ...[
                  const SizedBox(height: MoaSpace.s4),
                  Text(meta!, maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
                ],
                if (date != null) ...[
                  const SizedBox(height: MoaSpace.s4),
                  Text(date!, maxLines: 1, style: small),
                ],
              ]),
            ),
            const SizedBox(width: MoaSpace.s12),
            MoaIcon(MoaIcons.chevronRight, size: 18, color: c.ink),
          ]),
        ),
      ),
    );
  }
}

/// The page: [content] goes under the toggle ([rowGap] apart: 10 for rows).
/// [sortLabel] set: the floating sort button.
class CertificatesView extends StatelessWidget {
  const CertificatesView({
    super.key,
    required this.tab,
    required this.onTab,
    required this.content,
    this.showSearch = true,
    this.search,
    this.onSearch,
    this.onSearchChanged,
    this.sortLabel,
    this.onSort,
    this.onBack,
    this.physics,
    this.rowGap = 10,
    this.below,
    this.onVerify,
  });

  static const tabs = ['PINNED', 'ALL CERTIFICATES'];
  static const sortKey = ValueKey('certificates-sort');
  static const verifyKey = ValueKey('certificates-verify');

  /// "Verify a certificate" in the bar (moved here from Profile; not in
  /// Figma's T8, which draws no right slot: approved).
  final VoidCallback? onVerify;

  final int tab;
  final ValueChanged<int> onTab;
  final List<Widget> content;
  final bool showSearch;
  final TextEditingController? search;
  final ValueChanged<String>? onSearch;
  final ValueChanged<String>? onSearchChanged;
  final String? sortLabel;
  final VoidCallback? onSort;
  final VoidCallback? onBack;
  final ScrollPhysics? physics;
  final double rowGap;

  /// After the rows (a paging spinner).
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final header = <Widget>[
      if (showSearch) ...[
        MoaSearchField(
          hint: 'Search certificates',
          controller: search,
          actionLabel: 'Search',
          onAction: onSearch == null ? null : () => onSearch!(search?.text ?? ''),
          onSubmitted: onSearch,
          onChanged: onSearchChanged,
        ),
        const SizedBox(height: MoaSpace.s16),
      ],
      MoaToggleTabs(labels: tabs, selected: tab, onSelect: onTab),
      const SizedBox(height: MoaSpace.s16),
    ];
    return ColoredBox(
      color: c.bg,
      child: Column(children: [
        MoaAppBar(
          title: 'Certificates',
          onBack: onBack,
          actions: [
            if (onVerify != null)
              MoaAppBarIcon(
                  key: verifyKey, icon: MoaIcons.shieldCheck, label: 'Verify a certificate', onTap: onVerify),
          ],
        ),
        Expanded(
          child: Stack(children: [
            ListView(
              physics: physics,
              padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, 102),
              children: [
                ...header,
                for (final (i, w) in content.indexed) ...[if (i > 0) SizedBox(height: rowGap), w],
                if (below != null) below!,
              ],
            ),
            if (sortLabel != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: MoaSpace.s8,
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(MoaRadius.md),
                        boxShadow: const [BoxShadow(color: Color(0x33000000), offset: Offset(0, 8), blurRadius: 24)],
                      ),
                      child: MoaButton(
                        key: sortKey,
                        label: sortLabel!,
                        icon: MoaIcons.slidersHorizontal,
                        variant: MoaButtonVariant.ink,
                        onPressed: onSort,
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}
