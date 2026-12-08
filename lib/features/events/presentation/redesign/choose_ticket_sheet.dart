// Figma E3 "Choose a ticket" (535:22035, dark 535:22133): the sheet the
// event page opens before the registration form when the event sells more
// than one ticket type. Types come from `GET /events/{id}/ticket-types`
// (batch 5 item 10d: radio rows, already served).
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/events/domain/ticketing.dart';
import 'package:flutter/material.dart';

/// One row of the sheet, as plain data.
class TicketChoice {
  const TicketChoice({required this.id, required this.title, this.body, required this.price, this.enabled = true});

  final int id;
  final String title;
  final String? body;
  final String price;

  /// Off sale (sold out, not yet, ended): shown, not choosable.
  final bool enabled;

  /// A ticket type as a row: its description, then where it stands
  /// ("Only 3 left", "Sold out · waiting list open").
  factory TicketChoice.of(TicketType t) {
    final parts = [
      if ((t.description ?? '').trim().isNotEmpty) t.description!.trim(),
      if (t.statusLine != null) t.statusLine!,
    ];
    return TicketChoice(
      id: t.id,
      title: t.name,
      body: parts.isEmpty ? null : parts.join(' · '),
      price: priceLabel(t.price),
      enabled: t.onSale,
    );
  }
}

/// The sheet's look, fed plain data (the golden uses Figma's copy).
class ChooseTicketSheetView extends StatelessWidget {
  const ChooseTicketSheetView({
    super.key,
    required this.subtitle,
    required this.choices,
    required this.selected,
    required this.onSelect,
    required this.onContinue,
    this.note,
    this.onClose,
    this.bottomInset,
    this.expand = false,
  });

  final String subtitle;
  final List<TicketChoice> choices;
  final int? selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onContinue;

  /// "Free cancellation until …" (paid self-cancel, batch 4 item 4).
  final String? note;
  final VoidCallback? onClose;
  final double? bottomInset;

  /// Fill the height given (the golden's fixed frame) instead of hugging.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final chosen = choices.where((c) => c.id == selected).firstOrNull;
    final list = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 4, MoaSpace.s16, MoaSpace.s16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, c) in choices.indexed) ...[
          if (i > 0) const SizedBox(height: MoaSpace.s12),
          MoaRadioCard(
            key: ValueKey('ticket-choice-${c.id}'),
            title: c.title,
            body: c.body,
            meta: c.price,
            selected: c.id == selected,
            onTap: c.enabled ? () => onSelect(c.id) : null,
          ),
        ],
        if (note != null) ...[
          const SizedBox(height: MoaSpace.s12),
          MoaInfoNote(note!),
        ],
      ]),
    );
    return MoaSheetFrame(
      child: Column(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, children: [
        MoaSheetHeader(title: 'Choose a ticket', subtitle: subtitle, onClose: onClose),
        if (expand) Expanded(child: list) else Flexible(child: list),
        MoaSheetFooter(
          total: chosen?.price,
          totalNote: chosen == null ? null : '1 × ${chosen.title}',
          label: 'Continue',
          onPressed: chosen == null ? null : onContinue,
          bottomInset: bottomInset,
          buttonKey: const ValueKey('ticket-choice-continue'),
        ),
      ]),
    );
  }
}

/// Opens E3 over the page; the chosen type, or null when closed.
Future<TicketType?> showChooseTicketSheet(
  BuildContext context, {
  required List<TicketType> types,
  required String subtitle,
  int? initial,
  String? note,
}) {
  return showModalBottomSheet<TicketType>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: moaSheetScrim,
    builder: (_) => MoaThemeScope(
      child: _ChooseTicketSheet(types: types, subtitle: subtitle, initial: initial, note: note),
    ),
  );
}

class _ChooseTicketSheet extends StatefulWidget {
  const _ChooseTicketSheet({required this.types, required this.subtitle, this.initial, this.note});

  final List<TicketType> types;
  final String subtitle;
  final int? initial;
  final String? note;

  @override
  State<_ChooseTicketSheet> createState() => _ChooseTicketSheetState();
}

class _ChooseTicketSheetState extends State<_ChooseTicketSheet> {
  int? _selected;

  @override
  void initState() {
    super.initState();
    final onSale = widget.types.where((t) => t.onSale).toList();
    final initial = widget.types.where((t) => t.id == widget.initial && t.onSale).firstOrNull;
    // Figma: the first type that can be bought starts chosen.
    _selected = initial?.id ?? onSale.firstOrNull?.id;
  }

  @override
  Widget build(BuildContext context) {
    return ChooseTicketSheetView(
      subtitle: widget.subtitle,
      choices: [for (final t in widget.types) TicketChoice.of(t)],
      selected: _selected,
      note: widget.note,
      onSelect: (id) => setState(() => _selected = id),
      onContinue: () =>
          Navigator.of(context).pop(widget.types.where((t) => t.id == _selected).firstOrNull),
    );
  }
}
