// My ticket (Figma T3 546:23706, dark 546:24031), 393x852: the page on the
// primary teal, a white ticket card (poster strip, title, six facts, a
// perforation with two notches, the QR on white), "Brightness turned up"
// hint, and Add to wallet | Download in the sticky foot.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:flutter/material.dart';

/// One fact on the ticket: "Date / Sun 20 Dec".
typedef TicketFact = (String label, String value);

/// The ticket card itself (361 wide on a 393 phone).
class MoaTicketCard extends StatelessWidget {
  const MoaTicketCard({
    super.key,
    required this.poster,
    required this.title,
    required this.facts,
    required this.qr,
    this.notchColor,
    this.hint = 'Brightness turned up · show this at the gate',
    this.above,
  });

  /// The event's poster, cropped to the 88 px strip (centre).
  final Widget poster;
  final String title;

  /// Two to a row.
  final List<TicketFact> facts;

  /// The 198 px code, drawn on its own white tile.
  final Widget qr;

  /// The page colour the two notches are cut in (default the primary teal).
  final Color? notchColor;
  final String hint;

  /// In place of the QR (a club's designed ticket goes here).
  final Widget? above;

  static const qrSize = 198.0;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final notch = notchColor ?? c.linkText;
    final rows = <Widget>[];
    for (var i = 0; i < facts.length; i += 2) {
      Widget cell(TicketFact f) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(f.$1, style: MoaType.postByline.copyWith(color: c.muted)),
            const SizedBox(height: 2),
            Text(f.$2, style: MoaType.bodyStrong.copyWith(color: c.ink)),
          ]);
      rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: cell(facts[i])),
        const SizedBox(width: MoaSpace.s12),
        Expanded(child: i + 1 < facts.length ? cell(facts[i + 1]) : const SizedBox()),
      ]));
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MoaRadius.xl),
        boxShadow: const [BoxShadow(color: Color(0x1F000000), offset: Offset(0, 12), blurRadius: 32)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MoaRadius.xl),
        child: ColoredBox(
          color: c.bg,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(height: 88, child: ClipRect(child: poster)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(title, style: MoaType.sectionTitle.copyWith(color: c.ink)),
                for (final r in rows) ...[const SizedBox(height: 14), r],
              ]),
            ),
            SizedBox(
              height: 24,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  left: 16,
                  right: 16,
                  top: 11.25,
                  child: CustomPaint(size: const Size.fromHeight(1.5), painter: _Dashes(c.ink)),
                ),
                Positioned(left: -12, top: 0, child: _Notch(notch)),
                Positioned(right: -12, top: 0, child: _Notch(notch)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(children: [
                above ??
                    Container(
                      width: qrSize,
                      height: qrSize,
                      decoration: BoxDecoration(color: c.qr, borderRadius: BorderRadius.circular(MoaRadius.md)),
                      child: qr,
                    ),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  MoaIcon(MoaIcons.sun, size: 14, color: c.muted),
                  const SizedBox(width: 6),
                  Flexible(child: Text(hint, style: MoaType.postByline.copyWith(color: c.muted))),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(width: 24, height: 24, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

/// Figma's perforation: a 1.5 px line dashed 6 on, 6 off.
class _Dashes extends CustomPainter {
  _Dashes(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    final y = size.height / 2;
    for (double x = 0; x < size.width; x += 12) {
      canvas.drawLine(Offset(x, y), Offset((x + 6).clamp(0, size.width), y), p);
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}

/// A foot button.
typedef TicketAction = ({String label, MoaIcons icon, VoidCallback? onTap, Key? key});

/// The whole T3 screen under the status bar: bar, card, sticky foot.
class TicketScreenView extends StatelessWidget {
  const TicketScreenView({
    super.key,
    required this.card,
    this.above = const [],
    this.below = const [],
    this.onShare,
    this.onMore,
    this.primary,
    this.secondary,
    this.bottomInset,
    this.shareKey,
    this.moreKey,
  });

  final Widget card;

  /// Notes above the card (offline, answers asked for) and blocks under it
  /// (the quest).
  final List<Widget> above;
  final List<Widget> below;
  final VoidCallback? onShare;
  final VoidCallback? onMore;

  /// The foot's two buttons (ink | ghost): Add to wallet | Download on an
  /// iPhone. No primary (a void ticket): no foot.
  final TicketAction? primary;
  final TicketAction? secondary;
  final double? bottomInset;
  final Key? shareKey;
  final Key? moreKey;

  bool get showActions => primary != null;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return ColoredBox(
      color: c.linkText,
      child: Column(children: [
        MoaAppBar(
          title: 'Your ticket',
          inline: true,
          background: c.linkText,
          foreground: c.onPrimary,
          actions: [
            if (onShare != null)
              MoaAppBarIcon(icon: MoaIcons.share, label: 'Share ticket', onTap: onShare, key: shareKey),
            if (onMore != null) MoaAppBarIcon(icon: MoaIcons.moreVertical, label: 'More', onTap: onMore, key: moreKey),
          ],
        ),
        Expanded(
          child: Stack(children: [
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, 8, 16, showActions ? 119 : 32),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final a in above) ...[a, const SizedBox(height: 16)],
                  card,
                  for (final b in below) ...[const SizedBox(height: 16), b],
                ]),
              ),
            ),
            if (showActions)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: MoaStickyActions(
                  sideBySide: true,
                  solidInDark: true,
                  primaryLabel: primary!.label,
                  primaryIcon: primary!.icon,
                  onPrimary: primary!.onTap,
                  primaryKey: primary!.key,
                  secondaryLabel: secondary?.label,
                  secondaryIcon: secondary?.icon,
                  onSecondary: secondary?.onTap,
                  secondaryKey: secondary?.key,
                  bottomInset: bottomInset,
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

/// T4 (Figma 546:24075): the ink note over the ticket when the phone is
/// offline — the ticket still works at the door.
class MoaOfflineNote extends StatelessWidget {
  const MoaOfflineNote({super.key, this.text = defaultText});

  static const defaultText = 'You’re offline. This ticket still works at the door.';

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s14, vertical: MoaSpace.s10),
      decoration: BoxDecoration(color: c.inkSurface, borderRadius: BorderRadius.circular(MoaRadius.md)),
      child: Row(children: [
        MoaIcon(MoaIcons.wifiOff, size: 18, color: c.onInk),
        const SizedBox(width: MoaSpace.s10),
        // Figma rounds the 14/1.4 line to 20.
        Expanded(child: Text(text, style: MoaType.bodyStrong.copyWith(color: c.onInk, height: 20 / 14))),
      ]),
    );
  }
}
