import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_feedback.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/events/data/datasources/feedback_survey_datasource.dart';
import 'package:finnet/features/events/presentation/redesign/feedback_survey_view.dart';
import 'package:finnet/features/events/presentation/utils/event_errors.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The organisers' survey after an event, answered here (E15–E18): one
/// question a page (choice questions in a row share one), then the thanks.
/// The same survey as the website's `/feedback/{eventId}/{registrationId}?k=…`,
/// from the same link.
class FeedbackSurveyPage extends ConsumerStatefulWidget {
  final int eventId;
  final String registrationId;

  /// The link's key (`?k=`): the proof that this is the guest's own survey.
  final String surveyKey;

  /// Where the person's certificate opens (from the event page); null: the
  /// thanks has no certificate card.
  final String? certificateLocation;

  /// Signed in (from the event page): read the guest's own form
  /// (`/events/{id}/my-feedback`, backend batch 8, waits on deploy) and fall
  /// back to the link's when the server doesn't have it.
  final bool mine;

  /// The event's `certificate_after_feedback` (/events/info, backend batch
  /// 9): E15's intro says finishing unlocks the certificate.
  final bool certificateAfterFeedback;

  const FeedbackSurveyPage({
    super.key,
    required this.eventId,
    required this.registrationId,
    required this.surveyKey,
    this.certificateLocation,
    this.mine = false,
    this.certificateAfterFeedback = false,
  });

  static const nextKey = ValueKey('survey-next');

  @override
  ConsumerState<FeedbackSurveyPage> createState() => _FeedbackSurveyPageState();
}

class _FeedbackSurveyPageState extends ConsumerState<FeedbackSurveyPage> {
  FeedbackSurvey? _survey;
  String? _error;
  bool _loading = true;
  bool _sending = false;
  bool _done = false;
  bool _anonymous = true;
  bool _viaMine = false;
  int _step = 0;
  final Map<String, Object> _answers = {};
  final Map<String, Set<String>> _picked = {};
  final Map<String, TextEditingController> _texts = {};

  FeedbackSurveyDataSource get _source => ref.read(feedbackSurveyDataSourceProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _texts.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    if (widget.mine && widget.eventId > 0) {
      try {
        final survey = await _source.fetchMine(widget.eventId);
        if (!mounted) return;
        _viaMine = true;
        _show(survey);
        return;
      } catch (e) {
        final code = statusCodeOf(e);
        // No such route (not deployed) or no form for this account: the link.
        if (code != 404 && code != 405 || widget.surveyKey.isEmpty) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = code == 404
                ? 'This survey isn’t open.'
                : readableError(e, fallback: "We couldn't load the survey. Try again.");
          });
          return;
        }
      }
    }
    if (widget.surveyKey.isEmpty || widget.eventId <= 0) {
      setState(() {
        _loading = false;
        _error = "This link doesn't work. Open the one from your email.";
      });
      return;
    }
    try {
      final survey = await _source.fetch(widget.eventId, widget.registrationId, widget.surveyKey);
      if (!mounted) return;
      _show(survey);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = statusCodeOf(e) == 404
            ? "This link doesn't work. Open the one from your email."
            : readableError(e, fallback: "We couldn't load the survey. Try again.");
      });
    }
  }

  /// Shows the form, filled with the answers already given (my-feedback).
  void _show(FeedbackSurvey survey) {
    for (final q in survey.questions) {
      final given = survey.answers[q.key];
      if (given == null) continue;
      switch (q.kind) {
        case SurveyKind.rating:
        case SurveyKind.nps:
          if (given is int) _answers[q.key] = given;
        case SurveyKind.text:
          if (given is String) _texts.putIfAbsent(q.key, TextEditingController.new).text = given;
        case SurveyKind.single:
        case SurveyKind.multi:
          _picked[q.key] = {
            if (given is String) given,
            if (given is List<String>) ...given,
          };
      }
    }
    setState(() {
      _survey = survey;
      _anonymous = !survey.showName;
      _done = survey.submitted && !_viaMine;
      _loading = false;
    });
  }

  /// Pages of question indexes: choice questions in a row share one.
  static List<List<int>> _pages(List<SurveyQuestion> questions) {
    final pages = <List<int>>[];
    for (final (i, q) in questions.indexed) {
      if (q.isChoice && pages.isNotEmpty && questions[pages.last.last].isChoice) {
        pages.last.add(i);
      } else {
        pages.add([i]);
      }
    }
    return pages;
  }

  Map<String, Object> _collect() => {
        ..._answers,
        for (final q in _survey!.questions)
          if (_picked[q.key] case final Set<String> picked when picked.isNotEmpty)
            q.key: q.kind == SurveyKind.multi ? picked.toList() : picked.first,
        for (final e in _texts.entries)
          if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
      };

  Future<void> _send() async {
    final answers = _collect();
    if (answers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Answer at least one question.')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      if (_viaMine) {
        await _source.submitMine(widget.eventId, answers, showName: !_anonymous);
      } else {
        await _source.submit(widget.eventId, widget.registrationId, widget.surveyKey, answers,
            showName: _survey!.anonymousAllowed ? !_anonymous : null);
      }
      if (!mounted) return;
      setState(() => _done = true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(readableError(e, fallback: "That didn't send. Try again.")),
      ));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _close() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    return MoaThemeScope(
      child: Builder(builder: (context) {
        return Scaffold(
          backgroundColor: context.moa.bg,
          body: SafeArea(bottom: false, child: _body(context)),
        );
      }),
    );
  }

  Widget _message(BuildContext context, String text, {VoidCallback? retry}) {
    final c = context.moa;
    return Column(children: [
      MoaAppBar(title: 'Event feedback', inline: true, onBack: _close),
      Expanded(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              MoaIcon(MoaIcons.info, size: 40, color: c.muted),
              const SizedBox(height: MoaSpace.s16),
              Text(text, textAlign: TextAlign.center, style: MoaType.bodyRelaxed.copyWith(color: c.text)),
              if (retry != null) ...[
                const SizedBox(height: MoaSpace.s16),
                MoaButton(label: 'Try again', variant: MoaButtonVariant.ghost, onPressed: retry),
              ],
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _body(BuildContext context) {
    if (_loading) return const Center(child: AppSpinner());
    final survey = _survey;
    if (survey == null) return _message(context, _error ?? '', retry: _load);
    final club = survey.clubName.isEmpty ? null : survey.clubName;
    if (_done) {
      final certificate = widget.certificateLocation;
      final anonymous = survey.anonymousAllowed && _anonymous && (_viaMine || !survey.submitted);
      return FeedbackThanksView(
        title: survey.firstName.isEmpty ? 'Thanks!' : 'Thanks, ${survey.firstName}!',
        lede: [
          survey.submitted && !_viaMine
              ? 'Your answers already went to ${club ?? 'the organisers'}.'
              : 'Your answers went to ${club ?? 'the organisers'}.',
          if (anonymous) 'Your written answers arrive without your name.',
        ].join(' '),
        certificateName: certificate == null || survey.firstName.isEmpty ? null : survey.firstName,
        certificateEvent: survey.eventName,
        onCertificate: certificate == null ? null : () => context.pushReplacement(certificate),
        onBackToEvent: _close,
      );
    }

    final questions = survey.questions;
    final pages = _pages(questions);
    if (pages.isEmpty) return _message(context, 'Nothing to answer here.');
    final step = _step.clamp(0, pages.length - 1);
    final page = pages[step];
    final last = step == pages.length - 1;
    final n = questions.length;
    final minutes = (n * 15 / 60).ceil().clamp(1, 60);
    return FeedbackStepView(
      intro: step == 0
          ? MoaIntroCard(
              initials: _initials(survey.clubName),
              title: '$n quick ${n == 1 ? 'question' : 'questions'}'
                  '${survey.eventName.isEmpty ? '' : ' about ${survey.eventName}'}',
              body: 'About $minutes ${minutes == 1 ? 'minute' : 'minutes'}'
                  '${survey.certificateAfterFeedback || widget.certificateAfterFeedback ? ' · finishing unlocks your certificate' : ''}',
            )
          : null,
      progressLabel: page.length == 1
          ? 'Question ${page.first + 1} of $n'
          : 'Questions ${page.first + 1}–${page.last + 1} of $n',
      club: club,
      progress: (page.last + 1) / n,
      questions: [for (final i in page) _question(questions[i], alone: page.length == 1)],
      after: last && survey.anonymousAllowed
          ? MoaSwitchCard(
              icon: MoaIcons.eyeOff,
              title: 'Send without my name',
              body: 'The club sees your answers, not who wrote them',
              value: _anonymous,
              onChanged: (v) => setState(() => _anonymous = v),
            )
          : null,
      primaryLabel: last ? (_sending ? 'Sending…' : 'Submit') : 'Next',
      primaryIcon: last ? MoaIcons.send : null,
      primaryKey: FeedbackSurveyPage.nextKey,
      onPrimary: _sending ? null : (last ? _send : () => setState(() => _step = step + 1)),
      onBack: step == 0 ? null : () => setState(() => _step = step - 1),
      onClose: step == 0 ? _close : () => setState(() => _step = step - 1),
      bottomInset: MediaQuery.viewPaddingOf(context).bottom,
    );
  }

  static String _initials(String name) {
    final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    final s = words.length == 1
        ? words.first.substring(0, words.first.length < 2 ? words.first.length : 2)
        : '${words[0][0]}${words[1][0]}';
    return s.toUpperCase();
  }

  Widget _question(SurveyQuestion q, {required bool alone}) {
    switch (q.kind) {
      case SurveyKind.rating:
        return FeedbackScaleQuestion(
          label: q.label,
          min: 1,
          max: 5,
          picked: _answers[q.key] as int?,
          onPick: (n) => setState(() => _answers[q.key] = n),
          lowLabel: '1 · Poor',
          highLabel: '5 · Great',
          keyPrefix: 'survey-${q.key}',
        );
      case SurveyKind.nps:
        return FeedbackScaleQuestion(
          label: q.label,
          min: 0,
          max: 10,
          picked: _answers[q.key] as int?,
          onPick: (n) => setState(() => _answers[q.key] = n),
          lowLabel: '0 · Not likely',
          highLabel: '10 · Very likely',
          keyPrefix: 'survey-${q.key}',
        );
      case SurveyKind.text:
        return FeedbackTextQuestion(
          label: q.label,
          controller: _texts.putIfAbsent(q.key, TextEditingController.new),
          maxLength: FeedbackSurvey.textLimit,
          suggestions: q.suggestions,
          fieldKey: ValueKey('survey-${q.key}'),
        );
      case SurveyKind.single:
      case SurveyKind.multi:
        final multi = q.kind == SurveyKind.multi;
        final picked = _picked.putIfAbsent(q.key, () => <String>{});
        return FeedbackChoiceQuestion(
          label: q.label,
          large: alone,
          multi: multi,
          options: [for (final o in q.options) FeedbackOption(o.key, o.label, note: o.note)],
          picked: picked,
          onToggle: (k) => setState(() {
            if (multi) {
              if (!picked.remove(k)) picked.add(k);
            } else {
              picked
                ..clear()
                ..add(k);
            }
          }),
        );
    }
  }
}
