// "Message" on a speaker's page (E14, owner Q15b): a note to the club that
// hosts their talk. Backend batch 8 `POST /speakers/{slug}/message` keeps it
// in that club's inbox; the speaker's own address is never used.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_form.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:flutter/material.dart';

/// Opens the sheet; [send] sends the text and throws when it didn't go.
/// Answers true once sent.
Future<bool> showSpeakerMessageSheet(
  BuildContext context, {
  required String speakerName,
  required Future<void> Function(String message) send,
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: moaSheetScrim,
    builder: (_) => MoaThemeScope(child: _MessageSheet(speakerName: speakerName, send: send)),
  );
  return sent ?? false;
}

class _MessageSheet extends StatefulWidget {
  const _MessageSheet({required this.speakerName, required this.send});

  final String speakerName;
  final Future<void> Function(String message) send;

  static const fieldKey = ValueKey('speaker-message-field');
  static const sendKey = ValueKey('speaker-message-send');

  @override
  State<_MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends State<_MessageSheet> {
  final _text = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.length < 5) {
      setState(() => _error = 'Write a few more words.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.send(text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = switch (statusCodeOf(e)) {
          429 => 'You’ve sent a few already. Try again later.',
          401 => 'Sign in to send a message.',
          _ => extractErrorMessage(e, defaultMessage: 'That didn’t send. Try again.'),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: MoaSheetFrame(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MoaSheetHeader(
            title: 'Message ${widget.speakerName}',
            subtitle: 'Goes to the club hosting their talk',
            onClose: () => Navigator.of(context).pop(false),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 4, MoaSpace.s16, MoaSpace.s8),
            child: MoaTextField(
              label: 'Your message',
              controller: _text,
              hint: 'Say what you’d like to ask or share',
              maxLines: 6,
              minLines: 4,
              errorText: _error,
              fieldKey: _MessageSheet.fieldKey,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
            child: Text('The club replies to your account’s email.',
                style: MoaType.small.copyWith(color: c.muted)),
          ),
          MoaSheetFooter(
            label: _sending ? 'Sending…' : 'Send',
            onPressed: _sending ? null : _send,
            bottomInset: MediaQuery.viewPaddingOf(context).bottom,
            buttonKey: _MessageSheet.sendKey,
          ),
        ]),
      ),
    );
  }
}
