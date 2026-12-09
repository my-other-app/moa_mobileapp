// Participant guidelines (Figma E11 540:22936, dark 540:23042): the club's
// rules as cards; as the agree step (backend batch 4 item 7) an "I agree"
// box and Agree & continue in the sticky foot.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:flutter/material.dart';

/// One rule: a short title and what it says (either may be empty).
class GuidelineRule {
  const GuidelineRule(this.title, this.body);
  final String title;
  final String body;

  /// An icon picked from the rule's words; the server sends none.
  MoaIcons get icon {
    final t = '$title $body'.toLowerCase();
    bool has(List<String> words) => words.any(t.contains);
    if (has(['kind', 'harass', 'respect each', 'inclusive', 'behav'])) return MoaIcons.users;
    if (has([' id', 'id card', 'college', 'student', 'pass'])) return MoaIcons.graduationCap;
    if (has(['photo', 'camera', 'record', 'video'])) return MoaIcons.camera;
    if (has(['venue', 'safe', 'security', 'property', 'respect'])) return MoaIcons.shieldCheck;
    return MoaIcons.info;
  }
}

final _bullet = RegExp(r'^\s*(?:[-•*·]|\d+[.)])\s+');
final _lead = RegExp(r'^(.{2,48}?)(?::\s+|\s+[—–-]\s+)(.+)$', dotAll: true);

/// The organiser's free text as rules: bullet or numbered lines and blank-
/// line paragraphs are rules; a rule's first line, or the words before a
/// colon or dash, is its title.
List<GuidelineRule> parseGuidelines(String? text) {
  final lines = (text ?? '').replaceAll('\r\n', '\n').split('\n');
  final items = <String>[];
  var current = <String>[];
  void flush() {
    final t = current.join('\n').trim();
    if (t.isNotEmpty) items.add(t);
    current = [];
  }

  for (final line in lines) {
    if (line.trim().isEmpty) {
      flush();
    } else if (_bullet.hasMatch(line)) {
      flush();
      current.add(line.replaceFirst(_bullet, ''));
    } else {
      current.add(line.trim());
    }
  }
  flush();

  return [
    for (final item in items)
      if (item.contains('\n'))
        GuidelineRule(item.substring(0, item.indexOf('\n')).trim(),
            item.substring(item.indexOf('\n') + 1).replaceAll('\n', ' ').trim())
      else if (_lead.firstMatch(item) case final m?)
        GuidelineRule(m.group(1)!.trim(), m.group(2)!.trim())
      else
        GuidelineRule('', item),
  ];
}

/// DS rule card: 1 px ink border, radius 16, 14 in; a 36 px icon well.
class GuidelineRuleCard extends StatelessWidget {
  const GuidelineRuleCard(this.rule, {super.key});
  final GuidelineRule rule;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Container(
      padding: const EdgeInsets.all(MoaSpace.s14),
      decoration: BoxDecoration(
        border: Border.all(color: c.ink),
        borderRadius: BorderRadius.circular(MoaRadius.xl),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.sm)),
          alignment: Alignment.center,
          child: MoaIcon(rule.icon, size: 18, color: c.ink),
        ),
        const SizedBox(width: MoaSpace.s12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (rule.title.isNotEmpty)
              Text(rule.title, style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
            if (rule.title.isNotEmpty && rule.body.isNotEmpty) const SizedBox(height: 2),
            if (rule.body.isNotEmpty)
              Text(rule.body,
                  style: MoaType.bodyRelaxed.copyWith(
                      color: rule.title.isEmpty ? c.ink : c.muted, fontSize: 14, height: 1.5).opsz),
          ]),
        ),
      ]),
    );
  }
}

/// The 22 px tick box and its words.
class MoaAgreeRow extends StatelessWidget {
  const MoaAgreeRow({super.key, required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      checked: value,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: value ? c.accent : c.bg,
              border: Border.all(color: c.ink, width: 1.5),
              borderRadius: BorderRadius.circular(MoaRadius.sm),
            ),
            alignment: Alignment.center,
            child: value ? MoaIcon(MoaIcons.check, size: 14, color: c.onAccent) : null,
          ),
          const SizedBox(width: MoaSpace.s10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(label,
                  style: MoaType.bodyRelaxed.copyWith(color: c.ink, fontSize: 14, height: 1.5).opsz),
            ),
          ),
        ]),
      ),
    );
  }
}

class GuidelinesView extends StatelessWidget {
  const GuidelinesView({
    super.key,
    required this.title,
    required this.lede,
    required this.rules,
    this.agree = false,
    this.agreed = false,
    this.onAgreedChanged,
    this.onContinue,
    this.onBack,
    this.bottomInset,
  });

  static const agreeKey = ValueKey('guidelines-agree');
  static const continueKey = ValueKey('guidelines-continue');
  static const agreeLabel = 'I’ve read the guidelines and agree to follow them';

  final String title;
  final String lede;
  final List<GuidelineRule> rules;

  /// The agree step: the box and Agree & continue.
  final bool agree;
  final bool agreed;
  final ValueChanged<bool>? onAgreedChanged;
  final VoidCallback? onContinue;
  final VoidCallback? onBack;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final bottom = bottomInset ?? MediaQuery.viewPaddingOf(context).bottom;
    return ColoredBox(
      color: c.bg,
      child: Column(children: [
        MoaAppBar(title: 'Guidelines', inline: true, onBack: onBack),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, agree ? MoaSpace.s24 : bottom + 24),
            children: [
              Text(title, style: MoaType.displayL.copyWith(color: c.ink)),
              const SizedBox(height: MoaSpace.s16),
              Text(lede, style: MoaType.bodyRelaxed.copyWith(color: c.muted, fontSize: 15, height: 23 / 15).opsz),
              for (final r in rules) ...[
                const SizedBox(height: MoaSpace.s16),
                GuidelineRuleCard(r),
              ],
            ],
          ),
        ),
        if (agree)
          MoaStickyActions(
            above: [
              MoaAgreeRow(
                key: agreeKey,
                label: agreeLabel,
                value: agreed,
                onChanged: (v) => onAgreedChanged?.call(v),
              ),
            ],
            primaryKey: continueKey,
            primaryLabel: 'Agree & continue',
            onPrimary: agreed ? onContinue : null,
            bottomInset: bottom,
          ),
      ]),
    );
  }
}

/// The page: as the agree step it pops `true` once agreed.
class GuidelinesPage extends StatefulWidget {
  const GuidelinesPage({
    super.key,
    required this.guidelines,
    this.clubName,
    this.eventName,
    this.agree = false,
  });

  final String? guidelines;
  final String? clubName;
  final String? eventName;
  final bool agree;

  /// Opens the agree step; true when the person agreed.
  static Future<bool> ask(BuildContext context,
      {String? guidelines, String? clubName, String? eventName}) async {
    final agreed = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => GuidelinesPage(
          guidelines: guidelines, clubName: clubName, eventName: eventName, agree: true),
    ));
    return agreed ?? false;
  }

  @override
  State<GuidelinesPage> createState() => _GuidelinesPageState();
}

class _GuidelinesPageState extends State<GuidelinesPage> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    final club = widget.clubName?.trim();
    final event = widget.eventName?.trim();
    final who = club == null || club.isEmpty ? 'The club' : club;
    final at = event == null || event.isEmpty ? '' : ' at $event';
    final rules = parseGuidelines(widget.guidelines);
    return MoaThemeScope(
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: context.moa.bg,
          body: Padding(
            padding: EdgeInsets.only(top: MediaQuery.viewPaddingOf(context).top),
            child: GuidelinesView(
              title: widget.agree ? 'Before you register' : 'Participant guidelines',
              lede: widget.agree
                  ? '$who asks everyone$at to agree to these.'
                  : rules.isEmpty
                      ? '$who has not written guidelines$at.'
                      : 'What $who asks of everyone$at.',
              rules: rules,
              agree: widget.agree,
              agreed: _agreed,
              onAgreedChanged: (v) => setState(() => _agreed = v),
              onContinue: () => Navigator.of(context).pop(true),
              onBack: () => Navigator.of(context).pop(false),
            ),
          ),
        ),
      ),
    );
  }
}
