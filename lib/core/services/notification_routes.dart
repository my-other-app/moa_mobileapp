/// Where a tapped push, or its line in the inbox, opens: one table for both,
/// so the two always agree. Pure Dart, so the inbox's model and the tests
/// read it without Firebase.
///
/// The server's types and what each carries (`moa_backend`
/// `app/core/notifications/triggers.py`, `app/api/live/notify.py`,
/// `app/api/threads/service.py`, `app/api/checkins/after.py`):
///
/// | type                                 | opens                        |
/// | ------------------------------------ | ---------------------------- |
/// | `club_thread` (`thread_id`)          | the post                     |
/// | the live room's ([liveRoomTypes])    | the room, or the quiz        |
/// | `event_checkin` with `open: people`  | People Like You              |
/// | `new_event` (a followed club's)      | the event                    |
/// | `interest_match` (push) /            | the event                    |
/// | `nearby_event` (its inbox line)      |                              |
/// | `club_announcement` (to registrants) | the event                    |
/// | `speaker_event` (a followed          | the event                    |
/// | speaker's new talk)                  |                              |
/// | `event_reminder` (1 hour before an   | the ticket (by the event;    |
/// | online event, batch 18)              | else the event's page)       |
/// | `event_started`,                     | the event                    |
/// | `event_checkin`, `event_registered`, |                              |
/// | `event_invited`                      |                              |
/// | `volunteer_assigned` (push) /        | the event's door scanner     |
/// | `volunteer_added` (its inbox line)   |                              |
/// | `certificate_generated`              | My Certificates              |
/// | `share_kit` (`event_id`, to a club's | the event's share kit        |
/// | team when it publishes)              |                              |
/// | `waitlist_offer` (`token`, `url`)    | the claim screen             |
/// | `request_approved` (`token`)         | the ticket (`ticket_id`), or |
/// |                                      | the request's screen         |
/// | `request_approved_pay` (`token`)     | the claim screen, to pay     |
/// | `request_declined` (`token`)         | the request's screen         |
/// | `answers_needed` (`url`)             | the missing-answers screen,  |
/// |                                      | by the personal link         |
/// | `support_reply` (`case_id`)          | the help request's thread    |
/// | `network_saves` (`event_id`)         | who saved them, to save back |
/// | `network_recap` (`event_id`)         | the Network tab at the event |
/// | `quest_unlocked`,                    | the event's quest            |
/// | `quest_reward_held` (`event_id`; and |                              |
/// | any push that says `open: quest`)    |                              |
///
/// A push carries its event as the string `event_id`; an inbox line as its
/// `event` (and the push's data beside it).
library;

import 'package:finnet/features/social/domain/share_kit.dart';
import 'package:finnet/features/events/domain/missing_answers.dart';
import 'package:finnet/features/events/domain/registration_request.dart';
import 'package:finnet/features/events/domain/ticketing.dart';
import 'package:finnet/features/live/live_locations.dart';
import 'package:finnet/features/network/domain/network_links.dart';
import 'package:finnet/features/quests/quest_links.dart';
import 'package:finnet/features/support/domain/support.dart';

export 'package:finnet/features/support/domain/support.dart'
    show supportReplyType;

export 'package:finnet/features/social/domain/share_kit.dart' show shareKitType;

export 'package:finnet/features/network/domain/network_links.dart'
    show networkSavesType, networkRecapType;

export 'package:finnet/features/quests/quest_links.dart'
    show questUnlockedType, questRewardHeldType;

/// The pushes (and inbox lines) that open an event's live room.
const liveRoomTypes = {
  'event_live_join',
  'event_live_started',
  'event_live_qa',
  'event_live_update',
};

/// The pushes (and inbox lines) that open their event's page.
const eventPageTypes = {
  'event_started',
  'event_checkin',
  'event_registered',
  'event_invited',
  // A followed club's new event.
  'new_event',
  // A new event in the person's topics: the push says `interest_match`,
  // its line in the inbox `nearby_event`.
  'interest_match',
  'nearby_event',
  // The organiser's message to an event's registrants.
  'club_announcement',
  // A speaker the person follows is speaking at a newly published event
  // (speakers-contract.md: `speaker_event`, `{event_id, slug}`).
  'speaker_event',
};

/// "You're now a volunteer": the push says `volunteer_assigned`, its line in
/// the inbox `volunteer_added`. Both open the event's door scanner.
const volunteerTypes = {'volunteer_assigned', 'volunteer_added'};

/// "Your certificate is ready": `certificate_generated` (the server's type;
/// `certificate_ready` is the name its WhatsApp message goes by).
const certificateTypes = {'certificate_generated', 'certificate_ready'};

/// "A place opened up for you": a waiting list's offer
/// (`app/api/ticketing/waitlist.py`), with `token` and `url`.
const waitlistOfferType = 'waitlist_offer';

/// "Confirm each registration": the club confirmed a request (a free
/// ticket, registered), confirmed one for a paid ticket (pay to get it), or
/// declined one. Each carries the request's `token` and its `event_id`.
const requestApprovedType = 'request_approved';
const requestApprovedPayType = 'request_approved_pay';
const requestDeclinedType = 'request_declined';
const requestTypes = {
  requestApprovedType,
  requestApprovedPayType,
  requestDeclinedType,
};

/// "Hack Night needs 2 more details": a club's ask for the answers its
/// changed sign-up form is missing (feature-register
/// `missing-answers-contract.md` §2.1), with the person's own link (`url`,
/// `https://myotherapp.in/answers/{event}/{ref}?k=…`).
const answersNeededType = 'answers_needed';

/// Where a request push (or its inbox line) opens; [requestTypes] only.
///
/// - confirmed: the ticket when the push names it (`ticket_id`), else the
///   request's screen, which goes on to the ticket once it is there;
/// - confirmed, to pay: the claim screen, by the claim link's token
///   (`claim_token`, or the one in its `claim_url`) when the push has it;
///   else the request's screen told to go on to paying (`?next=pay`);
/// - declined: the request's screen, which says so (and the club's note).
///
/// The request's token is the push's `token`, or the one in its `url`
/// (`https://myotherapp.in/requests/...`). Without one: the event.
String? requestRouteFor(String type, int? eventId, Map<String, dynamic> data) {
  String? text(Object? value) {
    final s = value?.toString().trim();
    return s == null || s.isEmpty ? null : s;
  }

  final url = text(data['url']);
  final token = requestTokenFrom(text(data['token'])) ??
      (url != null && url.contains('/requests/')
          ? requestTokenFrom(url)
          : null);
  final eventPage = eventId == null ? null : '/events/$eventId';
  switch (type) {
    case requestApprovedType:
      final ticketId = text(data['ticket_id']);
      if (ticketId != null) return '/tickets/${Uri.encodeComponent(ticketId)}';
      return token == null ? eventPage : requestRoute(token);
    case requestApprovedPayType:
      final claimUrl = text(data['claim_url']) ?? url;
      final claim = claimTokenFrom(text(data['claim_token'])) ??
          (claimUrl != null && claimUrl.contains('/claim/')
              ? claimTokenFrom(claimUrl)
              : null);
      if (claim != null) return claimRoute(claim);
      return token == null ? eventPage : '${requestRoute(token)}?next=pay';
    default:
      return token == null ? eventPage : requestRoute(token);
  }
}

/// The live room in the app for a live push or its inbox line: the quiz for
/// [what] `quiz`, to join with the code on the screen; the room for anything
/// else (`room`, `qa`, `poll`, or none).
String liveJoinRoute(int eventId, Object? what) =>
    what == 'quiz' ? liveQuizLocation(eventId) : liveRoomLocation(eventId);

/// The event a push's [data] names (`event_id`, a string), or null.
int? eventIdIn(Map<String, dynamic> data) =>
    int.tryParse(data['event_id']?.toString().trim() ?? '');

/// Where a notification of [type] opens, about [eventId], with the push's
/// [data]; null when it opens nothing in the app.
///
/// `new_event` without an event opens its club (`club_id`), rather than
/// nothing.
String? notificationRoute(
  String? type, {
  int? eventId,
  Map<String, dynamic> data = const {},
}) {
  if (type == 'club_thread') {
    final threadId = data['thread_id']?.toString().trim();
    if (threadId == null || threadId.isEmpty) return null;
    return '/threads/${Uri.encodeComponent(threadId)}';
  }
  if (certificateTypes.contains(type)) return '/profile/certificates';
  if (type == shareKitType) {
    // "<Event> is live — share it", to the host club's team: the event's
    // share kit (social-posting-contract.md); the list without an event.
    return eventId == null ? shareKitsLocation : shareKitRoute(eventId);
  }
  if (type == waitlistOfferType) {
    // A place held from the waiting list: its claim screen, by the push's
    // `token`, or the one in its `url` (`https://myotherapp.in/claim/...`).
    final token = claimTokenFrom(data['token']?.toString()) ??
        claimTokenFrom(data['url']?.toString());
    if (token != null) return claimRoute(token);
    return eventId == null ? null : '/events/$eventId';
  }
  if (type != null && requestTypes.contains(type)) {
    return requestRouteFor(type, eventId, data);
  }
  if (type == supportReplyType) {
    // The support team answered: the request's thread, in Help and support
    // (support-leads-contract.md). Never the event, even with one named.
    return supportReplyRoute(data);
  }
  // Feature 4: "Ananya and 3 others saved your profile at DevFest", and
  // the morning-after "You met 12 people at DevFest".
  final network = networkPushRoute(type, eventId);
  if (network != null) return network;
  // "🎁 You unlocked Tier 1" and "Your T-shirt is waiting at the swag
  // desk": the event's quest. An app from before quests opens the event.
  final quest = questPushRoute(type, eventId, data['open']);
  if (quest != null) return quest;
  if (type == answersNeededType) {
    // The missing-answers screen, by the push's personal link; without one,
    // the event.
    return answersRouteFrom(data['url']?.toString()) ??
        (eventId == null ? null : '/events/$eventId');
  }
  if (eventId == null) {
    final clubId = int.tryParse(data['club_id']?.toString().trim() ?? '');
    return type == 'new_event' && clubId != null ? '/clubs/$clubId' : null;
  }
  if (liveRoomTypes.contains(type)) return liveJoinRoute(eventId, data['what']);
  if (type == 'event_checkin' && data['open']?.toString() == 'people') {
    return '/events/$eventId/people';
  }
  if (volunteerTypes.contains(type)) return '/volunteer/scanner/$eventId';
  if (eventPageTypes.contains(type)) return '/events/$eventId';
  // "Starts in 1 hour" (batch 18, online events): the ticket, where the
  // join link shows from 15 minutes before; the event's page when the phone
  // has no ticket for it (EventTicketPage).
  if (type == eventReminderType) return '/events/$eventId/ticket';
  return null;
}

/// The reminder push before an event (batch 18: 1 hour before an online
/// event), `{type, event_id, notification_id}`.
const eventReminderType = 'event_reminder';
