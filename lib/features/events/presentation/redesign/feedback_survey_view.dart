// Event feedback (Figma E15 scale 600:23347, E16 choices 600:23490, E17
// short answer 600:23643, E18 thank you 600:23778; dark 600:23441 …): one
// question a page (choices in a row share one), then the thank-you.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_feedback.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:flutter/material.dart';

/// One step of the form: the app bar, the intro (first step only), the
/// progress, the questions, an optional switch card, and the sticky foot.
class FeedbackStepView extends StatelessWidget {
  const FeedbackStepView({
    super.key,
    this.intro,
    required this.progressLabel,
    this.club,
    required this.progress,
    required this.questions,
    this.after,
    required this.primaryLabel,
    this.primaryIcon,
    this.primaryKey,
    required this.onPrimary,
    this.onBack,
    this.onClose,
    this.bottomInset,
  });

  final Widget? intro;
  final String progressLabel;
  final String? club;
  final double progress;
  final List<Widget> questions;

  /// Under the questions (E17's "Send without my name").
  final Widget? after;
  final String primaryLabel;
  final MoaIcons? primaryIcon;
  final Key? primaryKey;
  final VoidCallback? onPrimary;

  /// The foot's Back (a later step); null: Next alone.
  final VoidCallback? onBack;

  /// The app bar's back.
  final VoidCallback? onClose;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final body = <Widget>[
      if (intro != null) intro!,
      MoaQuestionProgress(label: progressLabel, trailing: club, value: progress),
      for (final q in questions) q,
      if (after != null) after!,
    ];
    return ColoredBox(
      color: c.bg,
      child: Stack(children: [
        Column(children: [
          MoaAppBar(title: 'Event feedback', inline: true, onBack: onClose),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, 119),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (i, w) in body.indexed) ...[if (i > 0) const SizedBox(height: MoaSpace.s20), w],
              ]),
            ),
          ),
        ]),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: MoaStickyActions(
            primaryLabel: primaryLabel,
            primaryIcon: primaryIcon,
            primaryKey: primaryKey,
            onPrimary: onPrimary,
            backLabel: onBack == null ? null : 'Back',
            onBack: onBack,
            bottomInset: bottomInset,
          ),
        ),
      ]),
    );
  }
}

/// E15: a big question and the 0–10 (or 1–5) scale.
class FeedbackScaleQuestion extends StatelessWidget {
  const FeedbackScaleQuestion({
    super.key,
    required this.label,
    required this.min,
    required this.max,
    this.picked,
    required this.onPick,
    this.lowLabel,
    this.highLabel,
    this.keyPrefix,
  });

  final String label;
  final int min;
  final int max;
  final int? picked;
  final ValueChanged<int> onPick;
  final String? lowLabel;
  final String? highLabel;
  final String? keyPrefix;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(label, style: MoaType.displayL.copyWith(color: c.ink)),
      const SizedBox(height: MoaSpace.s20),
      MoaScaleGrid(
        min: min,
        max: max,
        picked: picked,
        onPick: onPick,
        lowLabel: lowLabel,
        highLabel: highLabel,
        keyPrefix: keyPrefix,
      ),
    ]);
  }
}

class FeedbackOption {
  const FeedbackOption(this.key, this.label, {this.note});

  final String key;
  final String label;
  final String? note;
}

/// E16: a question with choice cards (check boxes when [multi]).
class FeedbackChoiceQuestion extends StatelessWidget {
  const FeedbackChoiceQuestion({
    super.key,
    required this.label,
    required this.options,
    required this.picked,
    required this.multi,
    required this.onToggle,
    this.large = false,
  });

  final String label;
  final List<FeedbackOption> options;
  final Set<String> picked;
  final bool multi;
  final ValueChanged<String> onToggle;

  /// Alone on its page: the 36 px title; sharing it: 30.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(label, style: (large ? MoaType.displayL : MoaType.sectionTitle).copyWith(color: c.ink)),
      if (multi) ...[
        const SizedBox(height: MoaSpace.s10),
        Text('Pick all that apply', style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
      ],
      for (final o in options) ...[
        const SizedBox(height: MoaSpace.s10),
        MoaChoiceCard(
          key: ValueKey('survey-choice-${o.key}'),
          title: o.label,
          subtitle: o.note,
          multi: multi,
          selected: picked.contains(o.key),
          onTap: () => onToggle(o.key),
        ),
      ],
    ]);
  }
}

/// E17: a question, "Optional", a 150 px box with a counter, and chips that
/// add a word to it.
class FeedbackTextQuestion extends StatelessWidget {
  const FeedbackTextQuestion({
    super.key,
    required this.label,
    required this.controller,
    required this.maxLength,
    this.optional = true,
    this.suggestions = const [],
    this.fieldKey,
  });

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final bool optional;
  final List<String> suggestions;
  final Key? fieldKey;

  void _add(String word) {
    final t = controller.text.trimRight();
    controller.text = t.isEmpty ? word : '$t${t.endsWith('.') || t.endsWith(',') ? '' : ','} $word';
    controller.selection = TextSelection.collapsed(offset: controller.text.length);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final style = MoaType.fieldValue.copyWith(color: c.ink);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(label, style: MoaType.displayL.copyWith(color: c.ink)),
      if (optional) ...[
        const SizedBox(height: MoaSpace.s10),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s8, vertical: 3),
            decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.sm)),
            child: Text('Optional',
                style: MoaType.small.copyWith(
                    color: c.muted,
                    height: 18 / 13,
                    fontWeight: FontWeight.w600,
                    fontVariations: const [FontVariation('wght', 600)]).opsz),
          ),
        ),
      ],
      const SizedBox(height: MoaSpace.s10),
      Container(
        height: 150,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.bg,
          border: Border.all(color: c.ink, width: 1.5),
          borderRadius: BorderRadius.circular(MoaRadius.md),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: TextField(
              key: fieldKey,
              controller: controller,
              expands: true,
              maxLines: null,
              maxLength: maxLength,
              textAlignVertical: TextAlignVertical.top,
              style: style,
              cursorColor: c.ink,
              decoration: const InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                counterText: '',
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          const SizedBox(height: MoaSpace.s8),
          ListenableBuilder(
            listenable: controller,
            builder: (_, __) => Text('${controller.text.characters.length}/$maxLength',
                textAlign: TextAlign.right, style: MoaType.postByline.copyWith(color: c.muted)),
          ),
        ]),
      ),
      if (suggestions.isNotEmpty) ...[
        const SizedBox(height: MoaSpace.s10),
        Wrap(spacing: MoaSpace.s8, runSpacing: MoaSpace.s8, children: [
          for (final s in suggestions) MoaChip(label: '+ $s', onTap: () => _add(s)),
        ]),
      ],
    ]);
  }
}

/// E18: thanks, what happens to the answers, and the certificate when there
/// is one.
class FeedbackThanksView extends StatelessWidget {
  const FeedbackThanksView({
    super.key,
    required this.title,
    required this.lede,
    this.certificateName,
    this.certificateEvent = '',
    this.onCertificate,
    required this.onBackToEvent,
    this.backLabel = 'Back to event',
  });

  final String title;
  final String lede;

  /// The name on the certificate art; null: no certificate card.
  final String? certificateName;
  final String certificateEvent;
  final VoidCallback? onCertificate;
  final VoidCallback onBackToEvent;
  final String backLabel;

  static const certificateKey = ValueKey('feedback-certificate');
  static const backKey = ValueKey('feedback-back');

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return ColoredBox(
      color: c.bg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 24, MoaSpace.s16, 50),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.only(top: 32, bottom: MoaSpace.s8),
            child: Column(children: [
              Container(
                width: 80,
                height: 80,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                child: MoaIcon(MoaIcons.check, size: 38, color: c.onAccent),
              ),
              const SizedBox(height: MoaSpace.s8),
              // Skia sets the 60/0.95 title ~1.5 px higher than Figma.
              Transform.translate(
                offset: const Offset(0, 1.5),
                child: Text(title,
                    textAlign: TextAlign.center,
                    style: MoaType.displayL.copyWith(
                      color: c.ink,
                      fontSize: 60,
                      height: 0.95,
                      letterSpacing: 0,
                    ).opsz),
              ),
              const SizedBox(height: MoaSpace.s8),
              Text(lede,
                  textAlign: TextAlign.center, style: MoaType.fieldValue.copyWith(color: c.muted, height: 23 / 15)),
            ]),
          ),
          if (certificateName != null) ...[
            const SizedBox(height: MoaSpace.s20),
            // The lime card keeps its light look in dark mode (as drawn).
            Theme(
              data: MoaTheme.light(),
              child: Builder(builder: (context) {
                final l = context.moa;
                return Container(
                  padding: const EdgeInsets.all(MoaSpace.s16),
                  decoration: BoxDecoration(color: l.accent, borderRadius: BorderRadius.circular(MoaRadius.xl)),
                  child: Column(children: [
                    MoaCertificateArt(name: certificateName!, event: certificateEvent),
                    const SizedBox(height: MoaSpace.s12),
                    Text('CERTIFICATE UNLOCKED',
                        style: MoaType.cardKicker.copyWith(color: l.onAccent, height: 16 / 12)),
                    const SizedBox(height: MoaSpace.s2),
                    Text('Certificate of participation · verified PDF',
                        textAlign: TextAlign.center,
                        style: MoaType.labelStrong.copyWith(color: l.onAccent, height: 19 / 15)),
                    const SizedBox(height: MoaSpace.s12),
                    MoaButton(
                      key: certificateKey,
                      label: 'View certificate',
                      icon: MoaIcons.award,
                      variant: MoaButtonVariant.ink,
                      expand: true,
                      onPressed: onCertificate,
                    ),
                  ]),
                );
              }),
            ),
          ],
          const SizedBox(height: MoaSpace.s20),
          Center(
            child: GestureDetector(
              key: backKey,
              onTap: onBackToEvent,
              child: Text(backLabel,
                  style: MoaType.bodyStrong
                      .copyWith(color: c.ink, decoration: TextDecoration.underline, decorationColor: c.ink)),
            ),
          ),
        ]),
      ),
    );
  }
}
