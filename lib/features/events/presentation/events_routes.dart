import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:finnet/common/models/events/event_model.dart';
import 'package:finnet/features/events/domain/event_page_rules.dart';
import 'package:finnet/features/events/domain/registration_request.dart';
import 'package:finnet/features/events/presentation/pages/answers_page.dart';
import 'package:finnet/features/events/presentation/pages/claim_offer_page.dart';
import 'package:finnet/features/events/presentation/pages/competition_page.dart';
import 'package:finnet/features/events/presentation/pages/event_form_page.dart';
import 'package:finnet/features/events/presentation/pages/event_ticket_page.dart';
import 'package:finnet/features/events/presentation/pages/feedback_survey_page.dart';
import 'package:finnet/features/events/presentation/pages/individual_event_page.dart';
import 'package:finnet/features/events/presentation/pages/networking_page.dart';
import 'package:finnet/features/events/presentation/pages/registration_request_page.dart';
import 'package:finnet/shared/widgets/poster_hero.dart';

// The event routes batch B adds, and the builders for the two event routes
// app_router.dart (batch D's) already has.
//
// Batch D: spread [eventsRoutes] into the router's top-level `routes`, and
// use [buildEventPage] and [buildEventRegisterPage] as the builders of
// `/events/:eventId` and `/events/:eventId/register`, so a slug opens its
// event rather than event 0.

/// The `:eventId` (or `:eventRef`) path parameter: an event's id or slug.
String eventRefOf(GoRouterState state) {
  final params = state.pathParameters;
  return (params['eventId'] ?? params['eventRef'] ?? '').trim();
}

/// `/events/:eventId`: the event page, by id (`/events/42`) or by slug
/// (`/events/hack-night`).
///
/// extra (from a card): `status` ('registered', 'attended',
/// 'awaitingPayment', 'finishPayment'), `ticketUrl`, `certificateUrl`;
/// `posterHero` and `posterHint`, for the card's poster to fly in.
/// `?live=room|quiz|poll` (a "join now" push) opens the live room at once.
/// `?ticket_type={id}` (a link to a hidden ticket type) shows that type too.
Widget buildEventPage(BuildContext context, GoRouterState state) {
  final ref = eventRefOf(state);
  final extra = state.extra is Map ? state.extra as Map : const {};
  return IndividualEventPage(
    // A new page for a new event: the state of one is not the next one's.
    key: ValueKey('event-$ref'),
    eventId: eventIdOf(ref),
    eventRef: ref,
    initialStatus: extra['status'] as String?,
    initialTicketUrl: extra['ticketUrl'] as String?,
    initialCertificateUrl: extra['certificateUrl'] as String?,
    openLiveRoom: state.uri.queryParameters.containsKey('live'),
    posterHero: extra['posterHero'] as String?,
    posterHint: extra['posterHint'] as PosterHint?,
    linkedTicketTypeId: linkedTicketTypeOf(state),
  );
}

/// The hidden ticket type a link names (`?ticket_type=`), or the one the
/// event page hands the form (extra `linkedTicketType`); null for none.
int? linkedTicketTypeOf(GoRouterState state) {
  final extra = state.extra is Map ? state.extra as Map : const {};
  final given = extra['linkedTicketType'];
  if (given is int) return given;
  return int.tryParse(state.uri.queryParameters['ticket_type'] ?? '');
}

/// `/events/:eventId/register`: the registration form.
///
/// extra (from the event page): `additionalDetails` (the questions),
/// `hasFee`, `isOnline`, the club's `clubName` and `clubUpdates` (it
/// offers "Get updates from `<club>` on WhatsApp"), the event's `eventName`,
/// and `requiresApproval` (the club reviews every registration). Without
/// them -- a link straight to the form -- the form reads the event itself.
Widget buildEventRegisterPage(BuildContext context, GoRouterState state) {
  final ref = eventRefOf(state);
  final extra = state.extra is Map ? state.extra as Map : const {};
  final questions = extra['additionalDetails'];
  return EventFormPage(
    eventId: eventIdOf(ref),
    eventRef: ref,
    additionalDetails: questions is List<AdditionalDetail> ? questions : null,
    hasFee: extra['hasFee'] as bool?,
    isOnline: extra['isOnline'] as bool?,
    clubName: extra['clubName'] is String ? extra['clubName'] as String : null,
    offersClubUpdates:
        extra['clubUpdates'] is bool ? extra['clubUpdates'] as bool : null,
    linkedTicketTypeId: linkedTicketTypeOf(state),
    chosenTicketTypeId:
        extra['chosenTicketType'] is int ? extra['chosenTicketType'] as int : null,
    eventName:
        extra['eventName'] is String ? extra['eventName'] as String : null,
    requiresApproval: extra['requiresApproval'] is bool
        ? extra['requiresApproval'] as bool
        : null,
    guidelines: extra['guidelines'] is String ? extra['guidelines'] as String : null,
    guidelinesAgreement: extra['guidelinesAgreement'] == true,
  );
}

/// `/events/:eventId/ticket`: the ticket to the event, found on the phone
/// by the event -- what the "Next up" home-screen widget opens, since it
/// never holds a ticket's code. The event's page when there is no ticket.
Widget buildEventTicketPage(BuildContext context, GoRouterState state) {
  final ref = eventRefOf(state);
  return EventTicketPage(key: ValueKey('event-ticket-$ref'), eventRef: ref);
}

/// The request [extra] carries (`request`), when it does.
RegistrationRequest? _requestIn(Object? extra) {
  final given = extra is Map ? extra['request'] : null;
  return given is RegistrationRequest ? given : null;
}

/// `/requests/:token`: where a registration under review stands (the API's
/// request). `?next=pay` (the "confirmed, pay" push) goes on to paying once
/// it is read; `?withdraw=1` (the email's "Cancel my registration") asks
/// whether to. extra: `request`, what the opener knows of it already.
Widget buildRequestPage(BuildContext context, GoRouterState state) {
  final token = state.pathParameters['token'] ?? '';
  return RegistrationRequestPage(
    key: ValueKey('request-$token'),
    token: token,
    initial: _requestIn(state.extra),
    openPay: state.uri.queryParameters['next'] == 'pay',
    askWithdraw: state.uri.queryParameters['withdraw'] == '1',
  );
}

/// `/events/request-sent`: the form's answer when the club reviews every
/// registration -- "You're registered!", over My events (as a
/// registration's success is), so Back shows it under review there. extra:
/// `request`, the request the registration answered with, and `email`, the
/// address the form was sent with (its link is emailed there).
Widget buildRequestSentPage(BuildContext context, GoRouterState state) {
  final request = _requestIn(state.extra);
  final token = request?.token ?? '';
  final extra = state.extra is Map ? state.extra as Map : const {};
  return RegistrationRequestPage(
    key: ValueKey('request-sent-$token'),
    token: token,
    initial: request,
    justSent: true,
    sentTo: extra['email'] is String ? extra['email'] as String : null,
  );
}

/// No request handed to `/events/request-sent` (the app restored there):
/// My events, which lists it.
String? requestSentRedirect(BuildContext context, GoRouterState state) =>
    _requestIn(state.extra) == null ? '/events' : null;

/// Route names, unique in the app's router.
abstract final class EventRouteNames {
  static const competition = 'eventCompetition';
  static const feedback = 'eventFeedback';
  static const answers = 'eventAnswers';
  static const people = 'eventPeople';
  static const claim = 'waitlistClaim';
  static const request = 'registrationRequest';
  static const requestSent = 'registrationRequestSent';
}

/// Batch B's new routes, top level (each opens over the tabs):
///
/// - `/events/:eventRef/compete` -- "Your team" (the website's address too);
///   needs an account.
/// - `/feedback/:eventId/:registrationId?k=…` -- the feedback survey, from
///   the link in the email (the website's address too); needs no account,
///   the link's key is the proof.
/// - `/events/:eventRef/people` -- People Like You: from the event page's
///   card, Home's "You're at" banner and the check-in push (`open:
///   people`); needs an account. extra: `eventName`, shown while it loads.
/// - `/claim/:token` -- a place offered from a waiting list (the website's
///   address too: the offer's email, WhatsApp and push link to it); needs
///   no account, the token is the proof.
/// - `/requests/:token` -- a registration at an event whose club reviews
///   every registration (the website's address too: its emails and pushes
///   link to it); needs no account, the token is the proof.
/// - `/answers/:eventId/:ref?k=…` -- the details a club asked for after
///   changing its sign-up questions, from the personal link in its email,
///   push and WhatsApp (the website's address too); needs no account, the
///   link's key is the proof -- or, signed in without one, the person's own
///   token.
final List<RouteBase> eventsRoutes = [
  GoRoute(
    path: '/requests/:token',
    name: EventRouteNames.request,
    builder: buildRequestPage,
  ),
  GoRoute(
    path: '/claim/:token',
    name: EventRouteNames.claim,
    builder: (context, state) {
      final token = state.pathParameters['token'] ?? '';
      return ClaimOfferPage(key: ValueKey('claim-$token'), token: token);
    },
  ),
  GoRoute(
    path: '/events/:eventRef/compete',
    name: EventRouteNames.competition,
    builder: (context, state) {
      final extra = state.extra is Map ? state.extra as Map : const {};
      return CompetitionPage(
        eventRef: eventRefOf(state),
        eventName: extra['eventName'] as String?,
      );
    },
  ),
  GoRoute(
    path: '/events/:eventRef/people',
    name: EventRouteNames.people,
    builder: (context, state) {
      final ref = eventRefOf(state);
      final extra = state.extra is Map ? state.extra as Map : const {};
      return NetworkingPage(
        key: ValueKey('people-$ref'),
        eventId: eventIdOf(ref) ?? 0,
        eventRef: ref,
        eventName: extra['eventName'] as String? ?? '',
      );
    },
  ),
  GoRoute(
    path: '/answers/:eventId/:ref',
    name: EventRouteNames.answers,
    builder: (context, state) {
      final eventId = state.pathParameters['eventId'] ?? '';
      final ref = state.pathParameters['ref'] ?? '';
      final key = state.uri.queryParameters['k'] ?? '';
      return AnswersPage(
        // Another person's link is another page.
        key: ValueKey('answers-$eventId-$ref-$key'),
        eventId: eventIdOf(eventId) ?? 0,
        personRef: ref,
        linkKey: key,
      );
    },
  ),
  GoRoute(
    path: '/feedback/:eventId/:registrationId',
    name: EventRouteNames.feedback,
    builder: (context, state) => FeedbackSurveyPage(
      eventId: eventIdOf(state.pathParameters['eventId'] ?? '') ?? 0,
      registrationId: state.pathParameters['registrationId'] ?? '',
      surveyKey: state.uri.queryParameters['k'] ?? '',
      certificateLocation: switch (state.extra) {
        {'certificate': final String location} => location,
        _ => null,
      },
      mine: switch (state.extra) {
        {'mine': true} => true,
        _ => false,
      },
      certificateAfterFeedback: switch (state.extra) {
        {'certificateAfterFeedback': true} => true,
        _ => false,
      },
    ),
  ),
];
