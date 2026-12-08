import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// One agenda line for [EventDetailBody].
class EventAgendaLine {
  const EventAgendaLine({required this.time, required this.title, this.place});
  final String time;
  final String title;
  final String? place;
}

/// One speaker for [EventDetailBody].
class EventSpeakerLine {
  const EventSpeakerLine({required this.name, this.role, this.photo, this.onTap});
  final String name;
  final String? role;
  final ImageProvider? photo;
  final VoidCallback? onTap;
}

/// One fact tile for [EventDetailBody].
class EventFact {
  const EventFact(this.emoji, this.label, this.value, {this.onTap, this.tapLabel});
  final String? tapLabel;
  final String emoji;
  final String label;
  final String value;
  final VoidCallback? onTap;
}

/// The event page's body (Figma E1 "body", 531:21705): poster, tags, title,
/// organiser, the facts grid, About, Agenda, Speakers, Venue and Need help?.
/// Plain data: the page feeds it from the event, the golden from Figma's
/// copy. [extra] goes after the facts (live strip, store, the old page's
/// sections not yet redesigned).
class EventDetailBody extends StatelessWidget {
  const EventDetailBody({
    super.key,
    this.poster,
    this.tags = const [],
    this.onTag,
    this.tagKeys = const [],
    required this.title,
    required this.clubName,
    required this.clubMeta,
    this.clubLogo,
    this.onClub,
    this.followLabel,
    this.onFollow,
    this.facts = const [],
    this.top = const [],
    this.beforeFacts = const [],
    this.extra = const [],
    this.tail = const [],
    this.about,
    this.highlights = const [],
    this.onReadMore,
    this.agenda = const [],
    this.onFullAgenda,
    this.speakers = const [],
    this.onAllSpeakers,
    this.speakerCardsGrow = true,
    this.venueName,
    this.venueTitle = 'Venue',
    this.venueDetail,
    this.venueOnline = false,
    this.onDirections,
    this.onGuidelines,
    this.onMessage,
    this.bottomPadding = 168,
    this.controller,
    this.physics,
  });

  final Widget? poster;
  final List<String> tags;

  /// A tag opens its topic; [tagKeys] (same order) keys them for finders.
  final ValueChanged<int>? onTag;
  final List<Key?> tagKeys;
  final String title;
  final String clubName;
  final String clubMeta;
  final ImageProvider? clubLogo;
  final VoidCallback? onClub;
  final String? followLabel;
  final VoidCallback? onFollow;
  final List<EventFact> facts;

  /// Above the poster (cancellation notice, high-demand strip).
  final List<Widget> top;

  /// Between the club and the facts (E10's "How the waitlist works").
  final List<Widget> beforeFacts;
  final List<Widget> extra;

  /// After Need help? (sponsors, the team, more from the club, similar).
  final List<Widget> tail;
  final String? about;

  /// "💡  Solve real problems…" lines under About: the leading emoji (in a
  /// 23 px slot, so the text lines up whatever the emoji font) and the text.
  final List<(String, String)> highlights;
  final VoidCallback? onReadMore;
  final List<EventAgendaLine> agenda;
  final VoidCallback? onFullAgenda;
  final List<EventSpeakerLine> speakers;
  final VoidCallback? onAllSpeakers;

  /// Q9b: cards grow to fit long roles; goldens pass false (as drawn).
  final bool speakerCardsGrow;
  final String? venueName;

  /// "Venue", or E2's "How to join" for an online event.
  final String venueTitle;
  final String? venueDetail;
  final bool venueOnline;
  final VoidCallback? onDirections;
  final VoidCallback? onGuidelines;
  final VoidCallback? onMessage;
  final double bottomPadding;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  static const agendaShown = 4;

  static TextStyle _line(Color color) => MoaType.fieldValue.copyWith(height: 23 / 15, color: color);
  static const speakersShown = 3;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final children = <Widget>[
      ...top,
      if (poster != null) poster!,
      if (tags.isNotEmpty)
        Wrap(spacing: MoaSpace.s8, runSpacing: MoaSpace.s8, children: [
          for (var i = 0; i < tags.length; i++)
            if (i < tagKeys.length && onTag != null)
              // A topic: a button that opens its page.
              Semantics(
                key: tagKeys[i],
                button: true,
                label: '${tags[i]} topic',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTag!(i),
                  child: MoaTag(tags[i]),
                ),
              )
            else
              MoaTag(tags[i]),
        ]),
      Text.rich(moaSpacedSpan(title, MoaType.displayL.copyWith(color: c.ink)), key: const ValueKey('event-title')),
      MoaOrgRow(
        key: const ValueKey('event-club'),
        name: clubName,
        meta: clubMeta,
        logo: clubLogo,
        onOpen: onClub,
        followLabel: followLabel,
        onFollow: onFollow,
      ),
      ...beforeFacts,
      if (facts.isNotEmpty)
        MoaInfoGrid(tiles: [
          for (final f in facts) MoaInfoTile(emoji: f.emoji, label: f.label, value: f.value, onTap: f.onTap, tapLabel: f.tapLabel)
        ]),
      if (about != null && about!.trim().isNotEmpty)
        Column(key: const ValueKey('event-about'), crossAxisAlignment: CrossAxisAlignment.start, children: [
          const MoaPlainSectionHead(title: 'About'),
          const SizedBox(height: MoaSpace.s10),
          // Figma's 15/150% lines round to 23 px.
          Text(about!, maxLines: 3, overflow: TextOverflow.ellipsis, style: _line(c.ink)),
          if (highlights.isNotEmpty) ...[
            const SizedBox(height: MoaSpace.s10),
            for (var i = 0; i < highlights.length; i++) ...[
              if (i > 0) const SizedBox(height: 6),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 23, child: Text(highlights[i].$1, style: _line(c.ink))),
                Expanded(child: Text(highlights[i].$2, style: _line(c.ink))),
              ]),
            ],
          ],
          if (onReadMore != null) ...[
            const SizedBox(height: MoaSpace.s10),
            GestureDetector(
              onTap: onReadMore,
              child: Text('Read more',
                  style: MoaType.bodyStrong
                      .copyWith(color: c.ink, decoration: TextDecoration.underline, decorationColor: c.ink)),
            ),
          ],
        ]),
      if (agenda.isNotEmpty)
        Column(key: const ValueKey('event-agenda'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MoaPlainSectionHead(
              title: 'Agenda', action: onFullAgenda == null ? null : 'Full agenda', onAction: onFullAgenda),
          for (final a in agenda.take(agendaShown)) MoaAgendaSlot(time: a.time, title: a.title, place: a.place),
        ]),
      if (speakers.isNotEmpty)
        Column(key: const ValueKey('event-speakers'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MoaPlainSectionHead(
              title: 'Speakers',
              action: onAllSpeakers == null ? null : 'All ${speakers.length}',
              onAction: onAllSpeakers),
          const SizedBox(height: MoaSpace.s12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            // Q9b: every card in the rail takes the tallest card's height.
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var i = 0; i < speakers.length; i++) ...[
                  if (i > 0) const SizedBox(width: MoaSpace.s12),
                  MoaSpeakerCard(
                      name: speakers[i].name,
                      role: speakers[i].role,
                      photo: speakers[i].photo,
                      onTap: speakers[i].onTap,
                      grow: speakerCardsGrow),
                ],
              ]),
            ),
          ),
        ]),
      if (venueName != null)
        Column(key: const ValueKey('event-venue'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MoaPlainSectionHead(
              title: venueTitle, action: onDirections == null ? null : 'Directions', onAction: onDirections),
          const SizedBox(height: MoaSpace.s10),
          MoaVenueCard(
            name: venueName!,
            detail: venueDetail,
            icon: venueOnline ? MoaIcons.video : MoaIcons.mapPin,
            onTap: onDirections,
          ),
        ]),
      if (onGuidelines != null || onMessage != null)
        Column(key: const ValueKey('event-help'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const MoaPlainSectionHead(title: 'Need help?'),
          if (onGuidelines != null)
            MoaHelpRow(
              key: const ValueKey('event-guidelines'),
              icon: MoaIcons.fileText,
              title: 'Participant guidelines',
              subtitle: 'What to bring, code of conduct',
              onTap: onGuidelines,
            ),
          if (onMessage != null)
            MoaHelpRow(
              key: const ValueKey('event-message'),
              icon: MoaIcons.message,
              title: 'Message the organiser',
              subtitle: 'Usually replies within a day',
              onTap: onMessage,
            ),
        ]),
      ...tail,
    ];
    // [extra] goes in as one block with no gap of its own: its sections
    // bring their own spacing, and draw nothing when they have nothing.
    final afterFacts = children.indexWhere((w) => w is MoaInfoGrid) + 1;
    final spaced = <Widget>[
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: MoaSpace.s20),
        if (i == afterFacts && extra.isNotEmpty)
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: extra),
        children[i],
      ],
      if (afterFacts == children.length && extra.isNotEmpty)
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: extra),
    ];
    // One page of fixed sections (no feed): built whole, as the old page
    // was, so what sits below the fold is there for finders and a11y.
    return SingleChildScrollView(
      controller: controller,
      physics: physics,
      padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, bottomPadding),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced),
    );
  }
}
