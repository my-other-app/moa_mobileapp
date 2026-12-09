// Rate the event (Figma E13 540:23088, dark 540:23212): five faces, "What
// stood out?" chips (when the server takes them, PARITY D11), an optional
// review and Submit.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_form.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:flutter/material.dart';

/// The five faces, worst first; a face's rating is its index + 1.
const rateFaces = [('😞', 'Bad'), ('😕', 'Meh'), ('🙂', 'Okay'), ('😀', 'Great'), ('🤩', 'Loved it')];

class RateEventView extends StatelessWidget {
  const RateEventView({
    super.key,
    required this.subtitle,
    required this.rating,
    required this.onRate,
    required this.review,
    required this.onSubmit,
    this.note,
    this.standouts,
    this.picked = const {},
    this.onPick,
    this.submitting = false,
    this.onClose,
    this.bottomInset,
    this.expand = false,
  });

  static const submitKey = ValueKey('rate-submit');

  final String subtitle;

  /// 1–5, or null before a face is picked.
  final int? rating;
  final ValueChanged<int> onRate;
  final TextEditingController review;
  final VoidCallback onSubmit;
  final String? note;

  /// "What stood out?" choices; null hides them (a server without D11).
  final List<String>? standouts;
  final Set<String> picked;
  final ValueChanged<String>? onPick;
  final bool submitting;
  final VoidCallback? onClose;
  final double? bottomInset;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final label = MoaType.bodyStrong.copyWith(color: c.ink);
    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 4, MoaSpace.s16, MoaSpace.s16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, f) in rateFaces.indexed) ...[
            if (i > 0) const SizedBox(width: MoaSpace.s8),
            Expanded(child: _Face(emoji: f.$1, label: f.$2, selected: rating == i + 1, onTap: () => onRate(i + 1))),
          ],
        ]),
        if (standouts != null && standouts!.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('What stood out?', style: label),
          const SizedBox(height: MoaSpace.s8),
          Wrap(spacing: MoaSpace.s8, runSpacing: MoaSpace.s8, children: [
            for (final s in standouts!)
              MoaChip(label: s, selected: picked.contains(s), onTap: onPick == null ? null : () => onPick!(s)),
          ]),
        ],
        const SizedBox(height: 18),
        Text('Anything else? (optional)', style: label),
        const SizedBox(height: MoaSpace.s8),
        SizedBox(
          height: 88,
          child: TextField(
            controller: review,
            maxLines: null,
            expands: true,
            maxLength: 500,
            textAlignVertical: TextAlignVertical.top,
            style: MoaType.body.copyWith(color: c.ink, height: 1.5),
            decoration: moaInputDecoration(context).copyWith(
              counterText: '',
              // Figma: 12 inside a 1 px line; the decorator adds its own 3.
              contentPadding: const EdgeInsets.fromLTRB(9, 13, 9, 11),
              hintText: 'What worked, what didn’t',
              hintStyle: MoaType.body.copyWith(color: c.muted, height: 1.5),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(MoaRadius.md),
                borderSide: BorderSide(color: c.ink),
              ),
            ),
          ),
        ),
      ]),
    );
    final foot = Container(
      padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s12, MoaSpace.s16,
          (bottomInset ?? MediaQuery.viewPaddingOf(context).bottom) + MoaSpace.s8),
      decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        MoaButton(
          key: submitKey,
          label: 'Submit',
          variant: MoaButtonVariant.ink,
          expand: true,
          onPressed: rating == null || submitting ? null : onSubmit,
        ),
        if (note != null) ...[
          const SizedBox(height: MoaSpace.s8),
          Text(note!, style: MoaType.postByline.copyWith(color: c.muted)),
        ],
      ]),
    );
    return MoaSheetFrame(
      child: Column(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, children: [
        MoaSheetHeader(title: 'How was it?', subtitle: subtitle, onClose: onClose),
        if (expand) Expanded(child: body) else Flexible(child: body),
        foot,
      ]),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.emoji, required this.label, required this.selected, required this.onTap});

  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          // Figma's picked face is a pixel taller (72), and the row with it.
          height: selected ? 72 : 71,
          padding: EdgeInsets.only(top: selected ? 11 : 10, bottom: 8),
          decoration: BoxDecoration(
            color: selected ? c.accent : c.bg,
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Column(children: [
            SizedBox(height: 27, child: Text(emoji, style: MoaType.cardTitle.copyWith(color: c.ink))),
            const SizedBox(height: 6),
            Text(label,
                maxLines: 1,
                style: MoaType.small.copyWith(
                    fontWeight: FontWeight.w600,
                    fontVariations: const [FontVariation('wght', 600)],
                    height: 1.4,
                    color: selected ? c.onAccent : c.muted).opsz),
          ]),
        ),
      ),
    );
  }
}

/// The sheet over the event page; answers with what was sent (rating,
/// review), or null when closed. [send] does the sending and says whether
/// it went (the sheet stays to try again when it didn't).
Future<void> showRateEventSheet(
  BuildContext context, {
  required String subtitle,
  required String note,
  List<String> standouts = const [],
  required Future<bool> Function(int rating, String? review, List<String> tags) send,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: moaSheetScrim,
    builder: (_) => MoaThemeScope(
        child: _RateSheet(subtitle: subtitle, note: note, standouts: standouts, send: send)),
  );
}

class _RateSheet extends StatefulWidget {
  const _RateSheet({required this.subtitle, required this.note, required this.standouts, required this.send});

  final String subtitle;
  final String note;
  final List<String> standouts;
  final Future<bool> Function(int rating, String? review, List<String> tags) send;

  @override
  State<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<_RateSheet> {
  int? _rating;
  bool _sending = false;
  final Set<String> _picked = {};
  final _review = TextEditingController();

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final rating = _rating;
    if (rating == null) return;
    setState(() => _sending = true);
    final text = _review.text.trim();
    final tags = [for (final s in widget.standouts) if (_picked.contains(s)) s];
    final ok = await widget.send(rating, text.isEmpty ? null : text, tags);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: RateEventView(
        subtitle: widget.subtitle,
        rating: _rating,
        onRate: (r) => setState(() => _rating = r),
        review: _review,
        onSubmit: _submit,
        submitting: _sending,
        note: widget.note,
        // "What stood out?" (`rating_chips`, batch 8): at most 5.
        standouts: widget.standouts.isEmpty ? null : widget.standouts,
        picked: _picked,
        onPick: (s) => setState(() {
          if (!_picked.remove(s) && _picked.length < 5) _picked.add(s);
        }),
        onClose: () => Navigator.of(context).pop(),
      ),
    );
  }
}
