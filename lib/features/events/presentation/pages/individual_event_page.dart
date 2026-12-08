import 'dart:async';

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/clubs/data/club_follow_service.dart';
import 'package:finnet/features/clubs/data/club_list_actions.dart';
import 'package:finnet/features/events/data/saved_events_repository.dart';
import 'package:finnet/features/events/presentation/redesign/event_detail_view.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finnet/features/payments/payment_confirmation.dart';
import 'package:finnet/features/payments/presentation/confirming_payment.dart';
import 'package:finnet/shared/widgets/rating_stars.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:finnet/common/models/events/event_model.dart';
import 'package:finnet/common/models/events/agenda_model.dart';
import 'package:finnet/common/models/events/cohost_model.dart';
import 'package:finnet/common/models/events/live_model.dart';
import 'package:finnet/common/models/events/event_page_model.dart';
import 'package:finnet/common/models/events/store_model.dart';
import 'package:finnet/features/events/data/datasources/live_remote_datasource.dart';
import 'package:finnet/features/events/data/live/live_stream_client.dart';
import 'package:finnet/features/live/live_routes.dart';
import 'package:finnet/features/events/domain/event_page_rules.dart';
import 'package:finnet/features/events/domain/registration_status.dart';
import 'package:finnet/features/support/presentation/support_routes.dart'
    show SupportLocations;
import 'package:finnet/features/events/presentation/providers/event_page_provider.dart';
import 'package:finnet/features/events/presentation/utils/event_calendar.dart';
import 'package:finnet/features/events/presentation/utils/event_sign_in.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/agenda_speakers.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/event_contact.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/event_backers.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/hosted_by.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/event_people.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/event_rail.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/event_section.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/register_bar_parts.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/registration_countdown.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/event_entries.dart';
import 'package:finnet/features/events/presentation/finish_payment.dart';
import 'package:finnet/features/events/presentation/utils/event_errors.dart';
import 'package:finnet/features/events/presentation/utils/registration_refusal.dart';
import 'package:finnet/features/events/presentation/widgets/merch_picker.dart';
import 'package:finnet/features/events/presentation/widgets/registration_feedback.dart';
import 'package:finnet/features/payments/checkout.dart';
import 'package:finnet/features/payments/domain/in_app_sale_policy.dart';
import 'package:finnet/features/payments/data/repositories/payment_repository_impl.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/topics/domain/entities/topic.dart';
import 'package:finnet/features/speakers/domain/speaker.dart';
import 'package:finnet/features/topics/domain/topic_rules.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:intl/intl.dart';
import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/core/resources/asset_resources.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:finnet/shared/utils/external_links.dart';
import 'package:finnet/shared/utils/image_url.dart';
import 'package:finnet/shared/widgets/event_poster_image.dart';
import 'package:finnet/shared/widgets/high_demand_chip.dart';
import 'package:finnet/shared/widgets/shimmer_widgets.dart';
import 'package:finnet/features/events/domain/entities/saved_ticket.dart';
import 'package:finnet/features/profile/domain/entities/certificate.dart';
import 'package:finnet/features/events/presentation/pages/ticket_view_page.dart';
import 'package:finnet/features/events/presentation/providers/saved_tickets_provider.dart';
import 'package:finnet/features/events/presentation/widgets/networking/people_like_you_card.dart';
import 'package:finnet/features/network/presentation/widgets/at_event_qr_row.dart';
import 'package:finnet/features/games/presentation/game_play_buttons.dart';
import 'package:finnet/features/quests/domain/quest.dart' show QuestFlag;
import 'package:finnet/features/quests/presentation/providers/quest_provider.dart';
import 'package:finnet/features/quests/presentation/widgets/quest_card.dart';
import 'package:finnet/core/utils/hours.dart';
import 'package:finnet/core/network/network_status.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/shared/widgets/poster_hero.dart';
import 'package:finnet/shared/widgets/pressable.dart';
import 'package:finnet/shared/widgets/toast.dart';
import 'package:finnet/features/events/data/ticketing_api.dart';
import 'package:finnet/features/events/domain/registration_request.dart';
import 'package:finnet/features/events/domain/ticketing.dart';
import 'package:finnet/features/events/presentation/providers/registration_requests_provider.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:finnet/features/events/presentation/widgets/ticketing/cancelled_notice.dart';
import 'package:finnet/features/events/presentation/widgets/ticketing/ticket_type_picker.dart';
import 'package:finnet/features/events/presentation/redesign/choose_ticket_sheet.dart';
import 'package:finnet/features/events/presentation/redesign/guidelines_view.dart';
import 'package:finnet/features/events/presentation/widgets/ticketing/waitlist_widgets.dart';
import 'package:finnet/shared/widgets/event_card.dart'
    show EventCard, EventCardStatus;
import 'package:finnet/shared/utils/share_origin.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';

/// The `status` a card sends in its extras for an event that has already
/// happened and that this person attended -- whether or not a certificate
/// came with it (EventCardStatus).
final _attendedStatuses = {
  EventCardStatus.attended.name,
  EventCardStatus.attendedNoCertificate.name,
  EventCardStatus.certificateRevoked.name,
};

class IndividualEventPage extends ConsumerStatefulWidget {
  /// The event's id, when it was opened by id.
  final int? eventId;

  /// The event's slug or id, as an address has it (`/events/hack-night`,
  /// `/events/42`). `/events/info/{ref}` takes either.
  final String? eventRef;
  final String? initialStatus;
  final String? initialTicketUrl;
  final String? initialCertificateUrl;

  /// Open the live room as soon as the page is up: a tapped "join now"
  /// push (`event_live_join`) lands here, so closing the room returns to
  /// the event.
  final bool openLiveRoom;

  /// The hero tag of the card's poster that opened this page, which flies
  /// into this page's poster; null from anywhere else.
  final String? posterHero;

  /// What that card knew of the poster, drawn while the event loads so the
  /// flight lands on the very poster the page then shows.
  final PosterHint? posterHint;

  /// A hidden ticket type a link named (`?ticket_type=`): shown with the
  /// others, and chosen on the form.
  final int? linkedTicketTypeId;

  /// Pull down: the event, its page (speakers, agenda, team) and the
  /// rest read again from the server.
  static const refreshKey = ValueKey('event-page-refresh');

  const IndividualEventPage({
    super.key,
    this.eventId,
    this.eventRef,
    this.initialStatus,
    this.initialTicketUrl,
    this.initialCertificateUrl,
    this.openLiveRoom = false,
    this.posterHero,
    this.posterHint,
    this.linkedTicketTypeId,
  }) : assert(eventId != null || eventRef != null,
            'An event page needs an id or a slug');

  /// The line by the register button on an event whose club reviews every
  /// registration.
  /// A payment the server is still confirming: its note, and Check payment.
  static const confirmingPaymentKey = ValueKey('event-confirming-payment');
  static const checkPaymentKey = ValueKey('event-check-payment');

  static const approvalNoteKey = ValueKey('event-approval-note');

  /// Over [approvalNoteKey]'s line, when the person has registered: "Your
  /// registration is under review", or confirmed.
  static const approvalTitleKey = ValueKey('event-approval-title');

  /// Under [approvalNoteKey]'s line, when the club declined the person's
  /// registration with a note: 'Tinkerhub said: "..."'.
  static const approvalQuoteKey = ValueKey('event-approval-quote');

  /// The event as it was asked for: [eventRef] when given, else [eventId].
  String get ref {
    final given = eventRef?.trim() ?? '';
    return given.isNotEmpty ? given : '${eventId ?? 0}';
  }

  @override
  ConsumerState<IndividualEventPage> createState() =>
      _IndividualEventPageState();
}

class _IndividualEventPageState extends ConsumerState<IndividualEventPage>
    with WidgetsBindingObserver, RefreshWhenBackOnline<IndividualEventPage> {
  // State variables for event fields.
  int? id;
  String? name;
  String? slug;
  Map<String, dynamic>? poster;
  DateTime? eventDateTime;
  double? duration;
  String? locationName;
  String? locationLink;
  bool? hasFee;
  int? regFee;
  bool? hasPrize;
  int? prizeAmount;
  bool? isOnline;
  DateTime? regStartDate;
  DateTime? regEndDate;
  Club? club;

  /// The clubs co-hosting the event with [club], by `/events/info`'s word;
  /// empty when it has none, or from a server older than co-hosting.
  List<EventCohost> infoCohosts = const [];
  Category? category;
  List<Interest> interests = [];

  /// The event's `topics`; null from a server that does not send them.
  List<Topic>? topics;
  List<AdditionalDetail> additionalDetails = [];
  double? rating;
  int? totalRating;
  String? about;
  String? contactPhone;
  String? contactEmail;
  String? url;

  // From /events/info, for the sections the website shows. The website's
  // own page (/discover/events) has more, and wins where both say.
  List<EventPerson> infoSpeakers = const [];
  String? infoGuidelines;
  bool infoGuidelinesAgreement = false;
  EventContact infoContact = EventContact.none;
  double? infoLat;
  double? infoLng;
  String? feedbackUrl;

  /// The event's id: known from the start when it was opened by id, and
  /// from `/events/info` when by slug. Null until then.
  int? get _eventId {
    final loaded = id;
    if (loaded != null && loaded > 0) return loaded;
    return widget.eventId ?? eventIdOf(widget.ref);
  }

  /// Whether this phone sells a place at this event: not a paid online
  /// event on an iPhone (canSellInApp, the owner's decision for 3.1.3(d)).
  bool get _sellable => canSellInApp(
        hasFee: hasFee ?? false,
        isOnline: isOnline ?? false,
      );

  /// The id, or 0 before it is known (no call is made with it then).
  int get _idOrZero => _eventId ?? 0;

  /// What the website's event page has for this event; null for a
  /// non-public event, before it loads, or when it can't. Watched at the
  /// top of [build], so tap handlers read the same copy the page shows.
  EventPageDetails? _page;

  // Registration/Attendance status
  bool isRegistered = false;
  bool isAttended = false;

  /// Whether the event has People Like You (its `networking`; null when
  /// not registered, or from an older server).
  bool? _networking;

  /// Registered for a paid event and not paid: no ticket until they pay.
  bool awaitingPayment = false;

  /// The organiser revoked this person's ticket (the event's own
  /// `ticket_revoked`).
  bool ticketRevoked = false;

  /// Revoked by the event's word, or by the saved tickets' (the list
  /// carries `ticket_revoked`; an event page from an older server may not).
  bool get _ticketRevoked {
    if (ticketRevoked) return true;
    final code = ticketCodeFromUrl(ticketUrl);
    if (code == null) return false;
    for (final saved in ref.read(savedTicketsProvider)) {
      if (saved.code == code) return saved.revoked;
    }
    return false;
  }

  /// The viewer's registration (`registration_id`), to pay for it directly.
  /// Null when not registered, or from an older server.
  String? registrationId;

  /// The server refused the payment because registration has closed. Only
  /// its word closes it: an unpaid registration can be paid for after the
  /// deadline, until the event ends.
  bool _paymentClosed = false;

  /// A payment for the registration is under way.
  bool _paying = false;

  /// Razorpay took a payment for the registration and the server hasn't
  /// confirmed it yet: the page says so and offers to check, never to pay
  /// again. Gone once a read shows it paid.
  bool _confirmingPayment = false;

  /// Opened from "Finish payment" on a list: start paying once loaded, once.
  bool _finishPaymentOnLoad = false;
  String? ticketUrl;
  String? certificateUrl;

  /// The organiser issued this person a certificate for the event and has
  /// not revoked it (the event's own `has_certificate`). Checking in is
  /// not one: an event whose club issued nothing has nothing to open.
  bool hasCertificate = false;

  /// The organiser issued one and took it back (`certificate_revoked`).
  bool certificateRevoked = false;

  double? userRating;
  int? userPosition;
  String? positionLabel;
  List<EventDownload> downloads = [];

  // The run of show, when the organiser has written one.
  Agenda agenda = const Agenda(items: []);

  bool isLoading = true;
  String? errorMessage;

  /// The deadline passed: at load, or while the countdown was showing.
  bool registrationClosed = false;

  /// The event's ticket types, what is left and the person's place in line
  /// (`ticketing`); null from a server without them.
  EventTicketing? _ticketing;

  /// The club called the event off (`status: "cancelled"`), by
  /// `/events/info`'s word.
  EventCancellation? _infoCancellation;

  /// Leaving the waiting list is under way.
  bool _leavingWaitlist = false;

  /// The club reviews every registration, by `/events/info`'s word
  /// (`requires_approval`).
  bool _infoRequiresApproval = false;

  /// The club reviews every registration ("Review registrations"): the
  /// button says how, and the form sends one for review (the API's
  /// request). By the event's word, its ticket types' or the website
  /// page's; false when none says.
  bool get _requiresApproval =>
      _infoRequiresApproval ||
      (_ticketing?.requiresApproval ?? false) ||
      (_page?.requiresApproval ?? false);

  /// The event's tickets as the page offers them: an event whose club
  /// reviews every registration has no waiting list, whatever its tickets
  /// say (people register, and the club reviews each one).
  /// Paid self-cancel's deadline (batch 4 item 4, `paid_self_cancel_until`
  /// on `/events/info`; waits on deploy): null when the club has it off or
  /// the server doesn't say.
  DateTime? _paidCancelUntil;

  EventTicketing? get _tickets =>
      _requiresApproval ? _ticketing?.withoutWaitlist() : _ticketing;

  /// The club's "High demand" label (no number), while the event is still
  /// to come or on.
  bool get _showsHighDemand => showsHighDemand(
        highDemand: _page?.highDemand ?? false,
        ended: _page?.phase == EventPhase.ended ||
            _registerState.kind == RegisterKind.ended,
        cancelled: _cancellation != null,
      );

  /// Cancelled, by `/events/info`'s word or the website page's.
  EventCancellation? get _cancellation =>
      _infoCancellation ?? _page?.cancellation;

  /// The clubs co-hosting the event with its host, by `/events/info`'s word
  /// or the website page's; none on an event only its club hosts (and from
  /// an older server), which the page then shows as it always did.
  List<EventCohost> get _cohosts => infoCohosts.isNotEmpty
      ? infoCohosts
      : (_page?.cohosts ?? const <EventCohost>[]);

  /// The event's own club, its host, in the co-hosts' shape.
  EventCohost get _host {
    final info = club;
    final page = _page?.club;
    final named = info != null && info.name.trim().isNotEmpty;
    return EventCohost(
      clubId: info != null && info.id > 0 ? info.id : (page?.id ?? 0),
      name: named ? info.name.trim() : (page?.name ?? 'Organizer'),
      slug: info != null && info.slug.isNotEmpty ? info.slug : (page?.slug ?? ''),
      logo: imageUrlFrom(info?.logo) ?? page?.logo,
    );
  }

  /// A club's page: the host's, or a co-host's.
  void _openClub(EventCohost club) => openDiscoverClub(context,
      id: club.clubId, slug: club.slug, name: club.name);

  /// A ticket held on it was paid for: a cancelled event's refund applies.
  bool get _paidTicket =>
      isRegistered && !awaitingPayment && (hasFee ?? false);

  @override
  void initState() {
    super.initState();
    // Set initial status from navigation if provided
    if (widget.initialStatus != null) {
      if (widget.initialStatus == 'registered') {
        isRegistered = true;
        ticketUrl = widget.initialTicketUrl;
      } else if (_attendedStatuses.contains(widget.initialStatus)) {
        isAttended = true;
        certificateUrl = widget.initialCertificateUrl;
        // A card hands over `certificate_url` only when the server sent
        // one, and the server sends it only for a certificate it will hand
        // over. Replaced by the event's own `has_certificate` on load.
        hasCertificate = certificateIdFromUrl(certificateUrl) != null;
        certificateRevoked =
            widget.initialStatus == EventCardStatus.certificateRevoked.name;
      } else if (widget.initialStatus == finishPaymentStatus ||
          widget.initialStatus == RegistrationStatus.awaitingPayment.name) {
        isRegistered = true;
        awaitingPayment = true;
        _finishPaymentOnLoad = widget.initialStatus == finishPaymentStatus;
      }
    }
    final liveSource = ref.read(liveRemoteDataSourceProvider);
    _live = LiveStreamClient<LiveFeed>(
      // Started only once the event has loaded, when its id is known.
      open: ({lastEventId, required abort}) => liveSource.openBannerStream(
        _idOrZero,
        lastEventId: lastEventId,
        abort: abort,
      ),
      poll: () => liveSource.fetchBanner(_idOrZero),
      parse: LiveFeed.tryParse,
      onData: (feed) {
        // A poll every 30 s around the event, and stream snapshots while
        // it is live: most say what the strip shows already, and redrawing
        // this whole page for them was wasted.
        if (mounted && feed != live) setState(() => live = feed);
      },
      // As the website: a stream only while the event is happening.
      shouldStream: (feed) => feed.isEventLive,
      // Without a stream (today's server), the strip is read every 30 s
      // while the page is in front, around the event's time.
      pollEvery: const Duration(seconds: 30),
      shouldPoll: _stripWorthPolling,
    );
    WidgetsBinding.instance.addObserver(this);
    _fetchData();
    if (widget.openLiveRoom) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openLiveRoom();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _live.shown();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _live.hidden();
      case AppLifecycleState.inactive:
        // A call coming in, the app switcher opening: still on screen.
        break;
    }
  }

  /// Pulled down: everything on the page asked of the server again. The
  /// website's part of the page (speakers, team, agenda's people) is read
  /// afresh too: it is otherwise read once, when the page opens, so an
  /// organiser's edit made while the page stayed open never showed.
  Future<void> _refresh() async {
    ref.invalidate(eventPageDetailsProvider(widget.ref));
    final id = _eventId;
    if (id != null &&
        id > 0 &&
        questWorthAsking(ref.read(questFlagsProvider), id)) {
      unawaited(ref.read(questProvider(id).notifier).refresh());
    }
    await _fetchData();
  }

  /// Back online: the event again, over the saved copy shown offline. A
  /// failure on screen retries by itself (ErrorView).
  @override
  void onBackOnline() {
    if (!isLoading && errorMessage == null) _fetchData();
  }

  RegistrationStatus get _status {
    if (isAttended) return RegistrationStatus.attended;
    if (awaitingPayment) return RegistrationStatus.awaitingPayment;
    if (isRegistered) return RegistrationStatus.registered;
    return RegistrationStatus.none;
  }

  /// The event: the saved copy at once when there is one, then the
  /// network's. It carries the person's registration and ticket, so it is
  /// saved encrypted (personal). The steps that need the server's word --
  /// finishing a payment, the agenda, the store, the live room -- run once,
  /// after the fresh answer (or after the saved one, offline).
  Future<void> _fetchData() async {
    var gotFresh = false;
    try {
      await APIService.instance.getSavedThenFresh(
        '/events/info/${Uri.encodeComponent(widget.ref)}',
        policy: CachePolicy.personal,
        onData: (data, {required fresh}) {
          _applyEvent(data);
          gotFresh = gotFresh || fresh;
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = readableError(
          e,
          fallback: 'Could not load this event.',
        );
        isLoading = false;
      });
      return;
    }
    if (!mounted || isLoading) return;
    // A link that named a hidden ticket type: the types again, with it.
    if (widget.linkedTicketTypeId != null) await _loadTicketing();
    if (!mounted) return;
    // A club that reviews every registration: the person's own registration
    // for it, if there is one, so the button opens it rather than
    // registering again -- open, or declined (or cancelled, expired,
    // closed) before. The event's `viewer_request` and
    // `viewer_last_request` say it; a server without them, My events' list.
    if (_requiresApproval &&
        !(_ticketing?.saysViewerRequests ?? false) &&
        ref.read(isAuthenticatedProvider)) {
      unawaited(ref
          .read(myRegistrationRequestsProvider.notifier)
          .refreshIfOlderThan(const Duration(seconds: 30)));
    }

    if (_finishPaymentOnLoad && gotFresh) {
      _finishPaymentOnLoad = false;
      if (awaitingPayment && !_eventEnded && _sellable) {
        unawaited(_finishPayment());
      }
    }
    await _fetchAgenda();
    await _fetchCatalog();
    if (!mounted) return;
    // The room fetched, as on every load; the stream follows while the
    // event is live, and while it streams there is nothing to fetch.
    _live.refresh();
  }

  /// Show [data], an `/events/info` answer (saved or fresh).
  void _applyEvent(Object? data) {
    if (!mounted) return;
    final Map<String, dynamic> raw = data is Map<String, dynamic>
        ? data
        : const <String, dynamic>{};

    // Parse the JSON response into an EventInfo model.
    EventInfo eventInfo = EventInfo.fromJson(raw);
    _paidCancelUntil = raw['paid_self_cancel'] == true
        ? DateTime.tryParse('${raw['paid_self_cancel_until'] ?? ''}')
        : null;
    final status = registrationStatusFrom(raw, carried: _status);

    // The event's quest, by its info's word (quests contract §8.5): the
    // card (here, on the ticket, in the scanner) asks for it only when it
    // is on, or switched off with a reward still held for the person.
    final questEvent = eventInfo.id > 0 ? eventInfo.id : _eventId;
    if (questEvent != null && questEvent > 0) {
      ref
          .read(questFlagsProvider.notifier)
          .note(questEvent, QuestFlag.fromJson(raw['quest']));
    }

    // Update state with the parsed values.
    setState(() {
      id = eventInfo.id;
      name = eventInfo.name;
      slug = eventInfo.slug;
      poster = eventInfo.poster;
      eventDateTime = eventInfo.eventDateTime;
      // EventInfo reads a missing or zero length as 0; the page shows "—".
      duration = eventInfo.duration > 0 ? eventInfo.duration : null;
      locationName = eventInfo.locationName;
      locationLink = eventInfo.locationLink;
      hasFee = eventInfo.hasFee;
      regFee = eventInfo.regFee;
      hasPrize = eventInfo.hasPrize;
      prizeAmount = eventInfo.prizeAmount;
      isOnline = eventInfo.isOnline;
      regStartDate = eventInfo.regStartDate;
      regEndDate = eventInfo.regEndDate;
      club = eventInfo.club;
      infoCohosts = eventInfo.cohosts;
      category = eventInfo.category;
      interests = eventInfo.interests;
      topics = eventInfo.topics;
      additionalDetails = eventInfo.additionalDetails;
      rating = eventInfo.rating;
      totalRating = eventInfo.totalRating;
      about = eventInfo.about;
      contactPhone = eventInfo.contactPhone;
      contactEmail = eventInfo.contactEmail;
      url = eventInfo.url;

      // New registration/attendance fields
      // IMPORTANT: Use API values if available, otherwise preserve navigation values
      // This ensures status from EventCard navigation is not lost.
      // `is_paid: false` is a registration still waiting for its payment:
      // it has no ticket to view yet.
      isAttended = status == RegistrationStatus.attended;
      isRegistered = status != RegistrationStatus.none;
      awaitingPayment = status == RegistrationStatus.awaitingPayment;
      // Confirmed: nothing to wait for any more.
      if (!awaitingPayment) _confirmingPayment = false;
      ticketRevoked = eventInfo.ticketRevoked;
      _networking = raw['networking'] is bool ? raw['networking'] as bool : null;
      registrationId = eventInfo.registrationId;
      // Only update URLs if API provides them
      if (eventInfo.ticketUrl != null && eventInfo.ticketUrl!.isNotEmpty) {
        ticketUrl = eventInfo.ticketUrl;
      }
      if (eventInfo.certificateUrl != null &&
          eventInfo.certificateUrl!.isNotEmpty) {
        certificateUrl = eventInfo.certificateUrl;
      }
      // The server's word on the certificate, which replaces whatever the
      // card guessed: issued and not revoked, or nothing.
      hasCertificate = eventInfo.hasCertificate;
      certificateRevoked = eventInfo.certificateRevoked;
      userRating = eventInfo.userRating;
      userPosition = eventInfo.userPosition;
      positionLabel = eventInfo.positionLabel;
      downloads = eventInfo.downloads;
      infoSpeakers = eventInfo.speakers;
      infoGuidelines = eventInfo.guidelines;
      infoGuidelinesAgreement = eventInfo.guidelinesAgreement;
      infoContact = eventInfo.contact;
      infoLat = eventInfo.lat;
      infoLng = eventInfo.lng;
      feedbackUrl = eventInfo.feedbackUrl;
      _infoCancellation = EventCancellation.of(raw);
      _infoRequiresApproval = jsonBool(raw['requires_approval']) ?? false;
      // An older server sends no `ticketing`: the page is as it was. The
      // hidden type a link named stays until the types are read again.
      final ticketing = EventTicketing.fromJson(raw['ticketing']);
      if (ticketing != null &&
          (widget.linkedTicketTypeId == null || _ticketing == null)) {
        _ticketing = ticketing;
      }

      isLoading = false;

      // CRITICAL: Check if registration is already closed IMMEDIATELY
      if (regEndDate != null && regEndDate!.isBefore(DateTime.now())) {
        registrationClosed = true;
      }
    });
  }

  /// Registers again with the same details: for a signed-in person's unpaid
  /// registration the server answers with that registration and what it owes.
  Future<Map<String, dynamic>> _registerAgain(
    int eventId,
    Map<String, dynamic> body,
  ) async {
    final response = await APIService.instance.request(
      '/events/registration/$eventId/register',
      DioMethod.post,
      param: body,
    );
    final data = response.data;
    return data is Map<String, dynamic> ? data : const <String, dynamic>{};
  }

  /// Pays for this event's unpaid registration, then refreshes the event so
  /// the ticket shows.
  Future<void> _finishPayment() async {
    if (_paying) return;
    if (!_sellable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(iosOnlineSaleBlockedMessage)),
      );
      return;
    }
    setState(() => _paying = true);
    try {
      var profile = ref.read(profileProvider).profile;
      if (profile == null) {
        await ref.read(profileProvider.notifier).loadProfile();
        profile = ref.read(profileProvider).profile;
      }
      final phone = (profile?.phone?.isNotEmpty ?? false)
          ? profile!.phone
          : profile?.whatsapp;
      final repository = ref.read(paymentRepositoryProvider);
      final outcome = await FinishPayment(
        register: _registerAgain,
        pay: ({
          required int eventId,
          required String registrationId,
          required String name,
          required String email,
          required String phone,
        }) =>
            RegistrationCheckout.pay(
          repository: repository,
          eventId: eventId,
          registrationId: registrationId,
          name: name,
          email: email,
          phone: phone,
          sellable: _sellable,
          whileConfirming: (confirming) =>
              showConfirmingPayment(context, confirming),
        ),
      ).run(
        eventId: _idOrZero,
        questions: additionalDetails,
        name: profile?.fullName ?? '',
        email: profile?.email ?? '',
        phone: phone,
        registrationId: registrationId,
      );
      if (!mounted) return;

      switch (outcome.result) {
        case FinishPaymentResult.paid:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Payment received. Your ticket is ready.')),
          );
          // Paid, whatever an older server (one without `is_paid`) can say;
          // the refresh brings the ticket.
          setState(() => awaitingPayment = false);
          await _fetchData();
        case FinishPaymentResult.notCompleted:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Payment not completed. Your registration is saved — tap Finish payment to try again.'),
            ),
          );
        case FinishPaymentResult.confirming:
          setState(() => _confirmingPayment = true);
          await _fetchData();
        case FinishPaymentResult.removed:
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content:
                    Text(outcome.message ?? registrationRemovedMessage)),
          );
          await _fetchData();
        case FinishPaymentResult.needsForm:
          await _openRegistrationForm();
        case FinishPaymentResult.closed:
          setState(() => _paymentClosed = true);
          await showRegistrationRefusal(context, outcome.refusal!);
        case FinishPaymentResult.refused:
          await showRegistrationRefusal(context, outcome.refusal!);
          await _fetchData();
        case FinishPaymentResult.failed:
          showPaymentFailure(context, outcome.failure!);
          await _fetchData();
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  /// The registration form, then whatever it was closed with: straight to
  /// the ticket or the payment when a refusal offered it. The event is
  /// fetched again either way -- a registration may now exist.
  Future<void> _openRegistrationForm() async {
    final signedIn = await ensureSignedInFor(
      context,
      ref,
      reason: 'Sign in to register for ${name ?? 'this event'}. '
          "You'll come back here.",
    );
    if (!signedIn || !mounted) return;
    // Figma E3: an event that sells more than one type asks which first.
    int? chosenType;
    final tickets = _tickets;
    if (tickets != null && tickets.requiresChoice && widget.linkedTicketTypeId == null) {
      final at = eventDateTime;
      final picked = await showChooseTicketSheet(
        context,
        types: tickets.types,
        subtitle: [if (name != null) name!, if (at != null) eventTileDate(at)].join(' · '),
        note: hasFee == true ? paidCancelNote(_paidCancelUntil, at) : null,
      );
      if (picked == null || !mounted) return;
      chosenType = picked.id;
    }
    final result = await context.push<Object?>(
      '/events/$_idOrZero/register',
      extra: {
        'additionalDetails': additionalDetails,
        'hasFee': hasFee ?? false,
        'isOnline': isOnline ?? false,
        // "Get updates from <club> on WhatsApp", for a club that offers it.
        'clubName': club?.name ?? '',
        'clubUpdates': club?.whatsappUpdates == true,
        if (widget.linkedTicketTypeId != null)
          'linkedTicketType': widget.linkedTicketTypeId,
        if (chosenType != null) 'chosenTicketType': chosenType,
        if (name != null) 'eventName': name,
        'requiresApproval': _requiresApproval,
        // Batch 4 item 7: "I agree" to these before registering.
        if (_guidelines != null) 'guidelines': _guidelines,
        'guidelinesAgreement': infoGuidelinesAgreement,
      },
    );
    if (!mounted) return;
    // The form left a payment the server is still confirming.
    if (result == paymentConfirmingResult) {
      setState(() => _confirmingPayment = true);
    }
    await _fetchData();
    if (!mounted) return;
    if (result == RegistrationAction.viewTicket && isRegistered) {
      if (awaitingPayment) return;
      _openTicket();
    } else if (result == RegistrationAction.finishPayment && awaitingPayment) {
      await _finishPayment();
    } else if (result == RegistrationAction.joinWaitlist &&
        !isRegistered &&
        !_requiresApproval) {
      await _joinWaitlist();
    }
  }

  /// The ticket types again: with the hidden type a link named, and the
  /// person's place in line. A failure keeps what the page has.
  Future<void> _loadTicketing() async {
    final id = _eventId;
    if (id == null) return;
    try {
      final ticketing = await ref
          .read(ticketingApiProvider)
          .ticketTypes(id, linked: widget.linkedTicketTypeId);
      if (ticketing != null && mounted) {
        setState(() => _ticketing = ticketing);
      }
    } catch (e) {
      debugPrint('Ticket types for $id: $e');
    }
  }

  /// "Join the waiting list": signed in (the offer comes by push to the
  /// account too, and leaving needs it), then who to tell and for which
  /// ticket. [type] is the one asked for, from the list of tickets.
  Future<void> _joinWaitlist({TicketType? type}) async {
    final signedIn = await ensureSignedInFor(
      context,
      ref,
      reason: 'Sign in to join the waiting list for ${name ?? 'this event'}.',
    );
    if (!signedIn || !mounted) return;
    var profile = ref.read(profileProvider).profile;
    if (profile == null) {
      await ref.read(profileProvider.notifier).loadProfile();
      if (!mounted) return;
      profile = ref.read(profileProvider).profile;
    }
    final phone = (profile?.phone?.isNotEmpty ?? false)
        ? profile!.phone
        : profile?.whatsapp;
    final entry = await showJoinWaitlistSheet(
      context,
      event: _idOrZero,
      ticketing: _tickets,
      api: ref.read(ticketingApiProvider),
      name: profile?.fullName,
      email: profile?.email,
      phone: phone,
      ticketTypeId: type?.id,
      clubName: _page?.club?.name ?? club?.name,
    );
    if (entry == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(joinedWaitlistMessage(entry))),
    );
    await _fetchData();
  }

  /// Leaves every place in line, once the person says so.
  Future<void> _leaveWaitlist() async {
    if (_leavingWaitlist || !await confirmLeaveWaitlist(context) || !mounted) {
      return;
    }
    setState(() => _leavingWaitlist = true);
    try {
      await ref.read(ticketingApiProvider).leaveWaitlist(_idOrZero);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You've left the waiting list.")),
      );
      await _fetchData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(readableError(e,
            fallback: "We couldn't take you off the waiting list. Try again.")),
      ));
    } finally {
      if (mounted) setState(() => _leavingWaitlist = false);
    }
  }

  /// The event's canonical address on the website.
  String get _canonicalUrl => eventCanonicalUrl(
        id: _idOrZero,
        slug: slug ?? _page?.slug,
        apiUrl: _page?.url,
      );

  /// Shares the event's page on the website.
  Future<void> _shareEvent() async {
    final link = _canonicalUrl;
    final box = context.findRenderObject() as RenderBox?;
    await Share.share(
      name == null || name!.isEmpty ? link : '$name\n$link',
      subject: name,
      sharePositionOrigin: anchoredShareOrigin(
          box == null ? null : box.localToGlobal(Offset.zero) & box.size),
    );
  }

  /// The agenda is public and optional: an event without one, or a failed
  /// call, simply shows no agenda section.
  Future<void> _fetchAgenda() async {
    try {
      final Response<dynamic> res = await APIService.instance.request(
        '/events/$_idOrZero/agenda',
        DioMethod.get,
        cache: CachePolicy.shared,
      );
      final data = res.data;
      if (data is Map<String, dynamic> && mounted) {
        setState(() => agenda = Agenda.fromJson(data));
      }
    } catch (_) {
      // Nothing to show; the event itself has loaded.
    }
  }

  /// The live room: a banner, a poll or a quiz up right now earns a strip.
  LiveFeed live = LiveFeed.empty;

  /// Keeps [live] current. The page fetches the room as it always has (on
  /// load and on each reload); while that -- or a snapshot -- says the event
  /// is live (`event.status`), the room's stream (`view=room`) keeps the
  /// strip current as long as the page is open and the app in front. Before
  /// the event, after it, and on a server without streams (today's answers
  /// 404) the one fetch is all there is. A failed fetch leaves the strip as
  /// it was: the room is optional; the event itself has loaded.
  late final LiveStreamClient<LiveFeed> _live;

  /// Whether the strip is worth reading every 30 s: from three hours before
  /// the event until six after it (or while its room says it is live), and
  /// never once the room has closed.
  bool _stripWorthPolling(LiveFeed? feed) {
    if (feed != null && feed.isClosed) return false;
    if (feed != null && feed.isEventLive) return true;
    final start = feed?.startsAt ?? eventDateTime;
    if (start == null) return false;
    final end = feed?.endsAt ?? start.add(hoursToDuration(duration ?? 0));
    final now = DateTime.now();
    return now.isAfter(start.subtract(const Duration(hours: 3))) &&
        now.isBefore(end.add(const Duration(hours: 6)));
  }

  /// Whether the live room is open to go into: the room says the event is
  /// live, or -- from a server that does not say -- the event's dates do.
  bool get _liveRoomOpen => live.eventStatus != null
      ? live.isEventLive
      : _registerState.kind == RegisterKind.live;

  /// The live room, in the app, on top of this page: Back comes back here.
  /// The strip rests while it is open, and is read again on the way back.
  Future<void> _openLiveRoom() async {
    _live.hidden();
    await openLiveRoom(context, _eventId ?? widget.ref, eventName: name);
    if (mounted) _live.shown();
  }

  /// A "Play ..." button for each game the event has on, under the live room's
  /// button; nothing when it has none.
  Widget _gameButtons() => _eventId == null || _ticketRevoked
      ? const SizedBox.shrink()
      : GamePlayButtons(eventId: _eventId!, eventRef: slug ?? _page?.slug);

  /// "OPEN THE LIVE ROOM" beside the ticket or the certificate, while the
  /// room is open.
  Widget _liveRoomButton() => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const ValueKey('open-live-room'),
            onPressed: _openLiveRoom,
            icon: const Icon(Icons.podcasts, size: 18),
            label: const Text('OPEN THE LIVE ROOM'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF2C333D),
              side: const BorderSide(color: Color(0xFF2C333D)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      );

  Widget _buildLiveStrip(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        border: Border.all(color: const Color(0xFFA7F3D0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF14B8A6),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'LIVE NOW',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: Color(0xFF0F766E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(live.headline, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _openLiveRoom,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2C333D),
              minimumSize: const Size.fromHeight(44),
            ),
            child: const Text('Open the live room'),
          ),
        ],
      ),
    );
  }

  /// What the event sells with its ticket; shown so people know before they register.
  StoreCatalog catalog = StoreCatalog.empty;

  Future<void> _fetchCatalog() async {
    try {
      final Response<dynamic> res = await APIService.instance.request(
        '/events/$_idOrZero/store/catalog',
        DioMethod.get,
        skipAuth: true,
        cache: CachePolicy.shared,
      );
      final data = res.data;
      if (data is Map<String, dynamic> && mounted) {
        setState(() => catalog = StoreCatalog.fromJson(data));
      }
    } catch (_) {
      // Nothing on sale, or nothing reachable; the event itself has loaded.
    }
  }

  Widget _buildStoreSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('On sale with your ticket', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        const Text('Pick these when you register and pay once.', style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
        const SizedBox(height: 8),
        for (final item in catalog.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      if (item.hasSizes) Text(item.variants.map((v) => v.label).join(' · '), style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                    ],
                  ),
                ),
                Text(item.isFree ? 'Free' : MerchPicker.rupees(item.price), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildAgendaSection(BuildContext context) {
    final time = DateFormat('HH:mm');
    final dayFormat = DateFormat('EEEE d MMMM');
    final days = agenda.byDay;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Agenda',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        for (final entry in days.entries) ...[
          if (days.length > 1) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 6),
              child: Text(
                dayFormat.format(entry.key).toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ],
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                for (var i = 0; i < entry.value.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: Colors.grey.shade300),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 72,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                time.format(entry.value[i].startsAt.toLocal()),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (entry.value[i].endsAt != null)
                                Text(
                                  '– ${time.format(entry.value[i].endsAt!.toLocal())}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      entry.value[i].title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (entry.value[i].parallel)
                                    Container(
                                      margin: const EdgeInsets.only(left: 8),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade200,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        'Parallel',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              // Its speakers from the event's speakers,
                              // each opening their page when they have one.
                              if (entry.value[i].speakers.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: AgendaSpeakers(
                                      speakers: entry.value[i].speakers),
                                ),
                              if (entry.value[i].detail.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    entry.value[i].detail,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ),
                              if (entry.value[i].description != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    entry.value[i].description!,
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.4,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  // ------------------------------------------- what the website shows too

  /// The speakers: the website API's, else /events/info's.
  List<EventPerson> get _speakers {
    final fromPage = _page?.speakers ?? const <EventPerson>[];
    return fromPage.isNotEmpty ? fromPage : infoSpeakers;
  }

  String? get _guidelines => _page?.guidelines ?? infoGuidelines;

  EventContact get _contact =>
      (_page?.contact ?? EventContact.none).or(infoContact);

  double? get _lat => _page?.lat ?? infoLat;
  double? get _lng => _page?.lng ?? infoLng;

  /// Directions to the venue in the phone's maps app; null with nothing to
  /// go on.
  Uri? get _directions => directionsUri(
        ios: defaultTargetPlatform == TargetPlatform.iOS,
        lat: _lat,
        lng: _lng,
        name: locationName ?? _page?.locationName,
        link: (locationLink?.isNotEmpty ?? false)
            ? locationLink
            : _page?.locationLink,
      );

  Future<void> _openDirections() async {
    final uri = _directions;
    if (uri == null) return;
    final opened = await ref.read(linkLauncherProvider)(uri);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't open your maps app")),
      );
    }
  }

  Future<void> _openLink(Uri uri, String failure) async {
    final opened = await ref.read(linkLauncherProvider)(uri);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failure)));
    }
  }

  /// "Add to calendar": the phone's calendar, or Google Calendar's page
  /// when there is no calendar app to take it.
  Future<void> _addToCalendar() async {
    final entry = calendarEntryFor(
      name: name ?? '',
      startsAt: eventDateTime,
      endsAt: _page?.endsAt,
      durationHours: duration,
      isOnline: isOnline ?? false,
      locationName: locationName,
      about: about,
      url: _canonicalUrl,
    );
    if (entry == null) return;
    final outcome = await addToCalendarWith(ref, entry);
    if (outcome == CalendarOutcome.failed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't open your calendar")),
      );
    }
  }

  /// Another event, from a rail: by id, which every router reads.
  void _openRailEvent(EventSummary event) {
    context.push(event.route);
  }

  /// "Your team": the competition page for this event.
  void _openCompetition() {
    context.push('/events/$_idOrZero/compete',
        extra: {'eventName': name ?? 'Event'});
  }

  /// The feedback survey: here, natively, from the link the server gave;
  /// the website's page inside the app for any other link.
  Future<void> _openFeedback() async {
    final link = feedbackUrl;
    if (link == null) return;
    final route = feedbackRouteFrom(link);
    if (route != null) {
      await context.push(route);
      return;
    }
    final uri = Uri.tryParse(link);
    if (uri != null) await _openLink(uri, "Couldn't open the survey");
  }

  /// Speakers, the agenda, the sponsors and partners, the venue,
  /// guidelines, the team, contact, and the rails -- the website's order --
  /// each only when there is something to show.
  List<Widget> _buildWebsiteSections(BuildContext context) {
    final page = _page;
    final team = page?.team ?? const <EventPerson>[];
    final clubName = page?.club?.name ?? club?.name;
    final clubId = club?.id ?? page?.club?.id;
    final more = page?.moreFromClub ?? const <EventSummary>[];
    final similar = page?.similar ?? const <EventSummary>[];
    final sponsors = page?.sponsors ?? const <EventBacker>[];
    final partners = page?.partners ?? const <EventBacker>[];
    return [
      // The event's own sponsors, then its partners: after the agenda, as on
      // the website.
      if (sponsors.isNotEmpty)
        EventBackersSection(
          key: const ValueKey('event-sponsors'),
          title: sponsors.length == 1 ? 'Sponsor' : 'Sponsors',
          backers: sponsors,
          onOpen: (uri) => _openLink(uri, "Couldn't open the link"),
        ),
      if (partners.isNotEmpty)
        EventBackersSection(
          key: const ValueKey('event-partners'),
          title: partners.length == 1 ? 'Partner' : 'Partners',
          backers: partners,
          onOpen: (uri) => _openLink(uri, "Couldn't open the link"),
        ),
      if (team.isNotEmpty)
        EventPeopleSection(
          key: const ValueKey('event-team'),
          // The host's team. On a co-hosted event "Hosted by" is the line
          // under the title, naming every club; this is only the host's.
          title: page?.teamSource == TeamSource.club
              ? (_cohosts.isEmpty
                  ? 'Hosted by ${clubName ?? 'the club'}'
                  : 'The team at ${clubName ?? 'the host'}')
              : 'Organising team',
          people: team,
          trailing: page?.teamSource == TeamSource.club &&
                  clubId != null &&
                  clubId > 0
              ? TextButton(
                  onPressed: () => context.push('/clubs/$clubId', extra: {
                    'clubSlug': club?.slug ?? page?.club?.slug ?? '',
                    'clubName': clubName ?? '',
                  }),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF2C333D),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('About the club'),
                )
              : null,
        ),
      if (more.isNotEmpty)
        EventRail(
          key: const ValueKey('rail-more-from-club'),
          title: 'More from ${clubName ?? 'this club'}',
          events: more,
          onOpen: _openRailEvent,
          onSeeAll: clubId == null || clubId <= 0
              ? null
              : () => context.push('/clubs/$clubId', extra: {
                    'clubSlug': club?.slug ?? page?.club?.slug ?? '',
                    'clubName': clubName ?? '',
                  }),
        ),
      if (similar.isNotEmpty)
        EventRail(
          key: const ValueKey('rail-similar'),
          title: 'Similar events',
          events: similar,
          onOpen: _openRailEvent,
        ),
    ];
  }

  /// The countdown reached the deadline while the page was open.
  void _onRegistrationClosed() {
    if (mounted && !registrationClosed) {
      setState(() => registrationClosed = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _live.close();
    super.dispose();
  }

  /// Shows date of event popup
  void _showDatePopup(BuildContext context) {
    final List<String> months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC'
    ];
    // The phone's calendar day.
    final at = eventDateTime?.toLocal();
    String formattedDate = at != null
        ? "${_getOrdinal(at.day)} ${months[at.month - 1]} ${at.year}"
        : 'N/A';

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                radius: 28,
                child: Image.asset(AssetResources.eventdate,
                    height: 28, width: 28),
              ),
              const SizedBox(height: 16),
              const Text(
                'Date of Event',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                formattedDate,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'BebasNeue',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shows registration fee popup
  void _showFeePopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                radius: 28,
                child:
                    Image.asset(AssetResources.regfee, height: 28, width: 28),
              ),
              const SizedBox(height: 16),
              const Text(
                'Registration Fee',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                hasFee == true ? '₹ $regFee' : 'Free',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'BebasNeue',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shows location popup with Open Maps button
  void _showLocationPopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                radius: 28,
                child:
                    Image.asset(AssetResources.location, height: 28, width: 28),
              ),
              const SizedBox(height: 16),
              const Text(
                'Location',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                locationName?.toUpperCase() ?? 'N/A',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'BebasNeue',
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    // Try locationLink first, fallback to Google Maps search
                    String mapsUrl;
                    if (locationLink != null && locationLink!.isNotEmpty) {
                      mapsUrl = locationLink!;
                    } else if (locationName != null &&
                        locationName!.isNotEmpty) {
                      mapsUrl =
                          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(locationName!)}';
                    } else {
                      return;
                    }
                    final Uri url = Uri.parse(mapsUrl);
                    // Never throws: no maps app is a no-op, not a crash.
                    await openExternally(url);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2C333D),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'OPEN MAPS',
                    style: TextStyle(
                      fontSize: 16,
                      fontFamily: 'BebasNeue',
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shows prize worth popup
  void _showPrizePopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                radius: 28,
                child: Image.asset(AssetResources.prize, height: 28, width: 28),
              ),
              const SizedBox(height: 16),
              const Text(
                'Prize Worth',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                hasPrize == true ? '₹ $prizeAmount' : 'None',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'BebasNeue',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shows time of event popup
  void _showTimePopup(BuildContext context) {
    String formattedTime =
        eventDateTime != null ? eventTimeLabel(eventDateTime!) : 'N/A';

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                radius: 28,
                child: Image.asset(AssetResources.eventtime,
                    height: 28, width: 28),
              ),
              const SizedBox(height: 16),
              const Text(
                'Time of Event',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                formattedTime,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'BebasNeue',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shows duration popup
  void _showDurationPopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                radius: 28,
                child:
                    Image.asset(AssetResources.duration, height: 28, width: 28),
              ),
              const SizedBox(height: 16),
              const Text(
                'Duration',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                duration == null ? '—' : hoursLabel(duration!),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'BebasNeue',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Helper to get ordinal suffix (1st, 2nd, 3rd, etc.)
  String _getOrdinal(int day) {
    if (day >= 11 && day <= 13) return '${day}TH';
    switch (day % 10) {
      case 1:
        return '${day}ST';
      case 2:
        return '${day}ND';
      case 3:
        return '${day}RD';
      default:
        return '${day}TH';
    }
  }

  /// Helper to get ordinal position text (1st, 2nd, 3rd, etc. lowercase)
  String _getOrdinalPosition(int position) {
    if (position >= 11 && position <= 13) return '${position}th';
    switch (position % 10) {
      case 1:
        return '${position}st';
      case 2:
        return '${position}nd';
      case 3:
        return '${position}rd';
      default:
        return '${position}th';
    }
  }

  /// Shows rating bottom sheet
  void _showRatingDialog(BuildContext context) {
    int selectedRating = 0;
    final reviewController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Title
              const Text(
                'RATE YOUR EXPERIENCE',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),

              // Description with club name
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                  children: [
                    const TextSpan(text: 'How '),
                    TextSpan(
                      text: club?.name ?? 'the organizer',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const TextSpan(
                      text:
                          ' do? Let them know your thoughts and help them improve for future events. Your feedback means everything! 💬✨',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Cat Emoji Rating
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(5, (index) {
                  final ratingEmojis = ['😾', '😿', '🐱', '😸', '😻'];
                  return GestureDetector(
                    onTap: () {
                      setDialogState(() {
                        selectedRating = index + 1;
                      });
                    },
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selectedRating == index + 1
                            ? const Color(0xFFE8F5E9)
                            : Colors.transparent,
                      ),
                      child: Center(
                        child: Text(
                          ratingEmojis[index],
                          style: const TextStyle(fontSize: 30),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),

              // Review Text Field
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: reviewController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Write Your Review',
                    hintStyle: TextStyle(color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: selectedRating > 0
                      ? () async {
                          Navigator.pop(context);
                          await _submitRating(
                              selectedRating, reviewController.text);
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2C333D),
                    disabledBackgroundColor: Colors.grey.shade300,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'SUBMIT',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Submit rating to API
  Future<void> _submitRating(int ratingValue, String? review) async {
    try {
      await APIService.instance.request(
        '/events/rate/$_idOrZero',
        DioMethod.post,
        param: {
          'rating': ratingValue,
          if (review != null && review.isNotEmpty) 'review': review,
        },
      );

      if (!mounted) return;
      setState(() {
        // The picker offers whole stars; the field holds the
        // server's float, so widen rather than narrow.
        userRating = ratingValue.toDouble();
      });

      if (mounted) {
        showToast(context, 'Thanks for your rating!',
            icon: Icons.star_rounded);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(readableError(
              e,
              fallback: "We couldn't submit your rating. Please try again.",
            )),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _page = ref.watch(eventPageDetailsProvider(widget.ref)).valueOrNull;
    // Loading and error handling.
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const Text(
            'Event Details',
            style: TextStyle(fontSize: 24, fontFamily: 'BebasNeue'),
          ),
        ),
        body: ShimmerEventDetail(
          poster: widget.posterHero == null
              ? null
              : PosterHero(
                  tag: widget.posterHero,
                  child: AspectRatio(
                    aspectRatio: posterAspectRatio,
                    child: EventPosterImage(
                      poster: widget.posterHint?.poster,
                      eventId: widget.eventId ?? widget.ref,
                      categoryId: widget.posterHint?.categoryId,
                      categoryName: widget.posterHint?.categoryName,
                      startsAt: widget.posterHint?.startsAt,
                      isOnline: widget.posterHint?.isOnline ?? false,
                      slot: PosterSlot.hero,
                      borderRadius: BorderRadius.circular(8.0),
                      placeholder: widget.posterHint
                          ?.cardPoster(widget.eventId ?? widget.ref),
                    ),
                  ),
                ),
        ),
      );
    }
    if (errorMessage != null) {
      debugPrint(errorMessage);
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const Text(
            'Event Details',
            style: TextStyle(fontSize: 24, fontFamily: 'BebasNeue'),
          ),
        ),
        body: ErrorView(
          message: errorMessage,
          onRetry: () {
            setState(() {
              isLoading = true;
              errorMessage = null;
            });
            _fetchData();
          },
        ),
      );
    }

    // Build the UI: the redesigned event page (Figma E1). The body and the
    // register foot are the redesign's; the page's own sections that Figma
    // has no frame for yet (live strip, quest, store, the attended notes)
    // sit between the facts and About, as before.
    final online = isOnline ?? _page?.isOnline ?? false;
    final host = _host;
    final followers = _page?.club?.followers ?? 0;
    final followersLine = followers <= 0
        ? null
        : followers == 1
            ? '1 follower'
            : '${NumberFormat.compact(locale: 'en').format(followers)} followers';
    // Co-hosts are named on "Hosted by …" under the facts.
    final clubMeta = followersLine ?? '';
    final saved = _eventId == null || !ref.watch(isAuthenticatedProvider)
        ? null
        : ref.watch(eventSavedProvider(_eventId!)).valueOrNull;
    final speakers = _speakers;
    final guidelines = _guidelines;
    final contact = _contact;
    final hasVenue = online ||
        (locationName?.isNotEmpty ?? false) ||
        (_lat != null && _lng != null);
    final aboutText = about?.trim();
    // Its topics (resolved from its interests on an older server), then its
    // interests, as Figma's plain tags; a topic opens its own page.
    final catalogue =
        ref.watch(topicCatalogueProvider).valueOrNull ?? const <Topic>[];
    final shownTopics = topics != null || topicsWorthShowing(catalogue)
        ? resolveTopics(
            declared: topics,
            interests: [for (final i in interests) i.toEntity()],
            catalogue: catalogue)
        : const <Topic>[];
    final venue = online
        ? 'Online event'
        : (locationName ?? _page?.locationName ?? 'Venue to be announced');
    final venueDetail = online
        ? (hasFee == true
            ? 'Link appears in your ticket after payment'
            : 'Link appears in your ticket after you register')
        : (_lat != null && _lng != null ? 'Pinned on the map' : null);
    return MoaThemeScope(
      child: Builder(builder: (context) {
        final c = context.moa;
        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            bottom: false,
            child: Stack(children: [
              Column(children: [
                MoaAppBar(
                  title: category?.name ?? 'Event',
                  inline: true,
                  actions: [
                    MoaAppBarIcon(
                        key: const ValueKey('event-share'),
                        icon: MoaIcons.share,
                        label: 'Share event',
                        onTap: _shareEvent),
                    // Saved events (batch 4 item 6): hidden on a server
                    // without them, and signed out.
                    if (saved != null)
                      MoaAppBarIcon(
                          key: const ValueKey('event-save'),
                          icon: MoaIcons.bookmark,
                          label: saved ? 'Saved' : 'Save',
                          filled: saved,
                          onTap: () => _toggleSaved(saved)),
                  ],
                ),
                Expanded(
                  child: AppRefresh(
                    key: IndividualEventPage.refreshKey,
                    color: c.ink,
                    onRefresh: _refresh,
                    child: EventDetailBody(
                      physics: const AlwaysScrollableScrollPhysics(),
                      bottomPadding: 200,
                      top: [
                        if (_cancellation case final cancelled?)
                          CancelledNotice(
                            cancellation: cancelled,
                            registered: isRegistered,
                            paid: _paidTicket,
                          ),
                      ],
                      // Event poster, or its drawn cover when it has none --
                      // where a card's poster flies to (and back from).
                      poster: PosterHero(
                        tag: widget.posterHero,
                        child: AspectRatio(
                          aspectRatio: posterAspectRatio,
                          child: EventPosterImage(
                            poster: poster,
                            eventId: _eventId ?? widget.ref,
                            categoryId:
                                (category?.id ?? 0) != 0 ? category!.id : null,
                            categoryName: category?.name,
                            startsAt: eventDateTime,
                            isOnline: isOnline ?? false,
                            slot: PosterSlot.hero,
                            borderRadius: BorderRadius.circular(8.0),
                            placeholder: widget.posterHint
                                ?.cardPoster(_eventId ?? widget.ref),
                          ),
                        ),
                      ),
                      tags: [
                        for (final t in shownTopics) t.name,
                        for (final i in interests) i.name,
                      ],
                      tagKeys: [
                        for (final t in shownTopics)
                          ValueKey('topic-chip-${t.slug}'),
                      ],
                      onTag: (i) {
                        if (i < shownTopics.length) {
                          context.push(topicLocation(shownTopics[i].slug));
                        }
                      },
                      title: name ?? 'Event',
                      clubName: host.name,
                      clubMeta: clubMeta,
                      clubLogo: host.logo == null || host.logo!.isEmpty
                          ? null
                          : NetworkImage(host.logo!),
                      onClub: host.clubId > 0 ? () => _openClub(host) : null,
                      followLabel: _followLabel(host.clubId),
                      onFollow: () => _toggleFollow(host.clubId),
                      beforeFacts: [
                        if (_waitlistCard() case final card?) card,
                      ],
                      facts: _facts(context, online),
                      extra: _sectionsAfterFacts(context),
                      about: aboutText == null || aboutText.isEmpty
                          ? 'Event description not available.'
                          : aboutText,
                      onReadMore: (aboutText?.length ?? 0) > 160
                          ? () => _showSheet(
                              context,
                              'About',
                              Text(aboutText!,
                                  style: MoaType.fieldValue
                                      .copyWith(height: 1.5, color: c.ink)))
                          : null,
                      agenda: [
                        for (final a in agenda.items)
                          EventAgendaLine(
                              time: DateFormat('HH:mm').format(a.startsAt.toLocal()),
                              title: a.title,
                              place: a.location),
                      ],
                      onFullAgenda: agenda.items.isEmpty
                          ? null
                          : () => _showSheet(
                              context, 'Agenda', _buildAgendaSection(context)),
                      speakers: [
                        for (final p in speakers)
                          EventSpeakerLine(
                            name: p.name,
                            role: p.role,
                            photo: imageUrlFrom(p.photo) == null
                                ? null
                                : NetworkImage(imageUrlFrom(p.photo)!),
                            onTap: p.profileSlug == null
                                ? () => showPersonSheet(context, p)
                                : () => context.push(speakerRoute(p.profileSlug!)),
                          ),
                      ],
                      onAllSpeakers: speakers.length > EventDetailBody.speakersShown
                          ? () => _showSheet(
                              context,
                              'Speakers',
                              EventPeopleSection(
                                  title: 'Speakers',
                                  people: speakers,
                                  speakers: true))
                          : null,
                      venueName: hasVenue ? venue : null,
                      venueTitle: online ? 'How to join' : 'Venue',
                      venueDetail: venueDetail,
                      venueOnline: online,
                      onDirections: online || _directions == null ? null : _openDirections,
                      onGuidelines: guidelines == null
                          ? null
                          : () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => GuidelinesPage(
                                  guidelines: guidelines,
                                  clubName: club?.name,
                                  eventName: _page?.name,
                                ),
                              )),
                      onMessage: contact.isEmpty && !_canGetHelp
                          ? null
                          : () => _showSheet(
                              context,
                              'Message the organiser',
                              EventContactSection(
                                contact: contact,
                                onEmail: contact.email == null
                                    ? null
                                    : () => _openLink(
                                        Uri(scheme: 'mailto', path: contact.email),
                                        "Couldn't open your email app"),
                                onCall: contact.dialable == null
                                    ? null
                                    : () => _openLink(
                                        Uri(scheme: 'tel', path: contact.dialable),
                                        "Couldn't start a call"),
                                onGetHelp: _canGetHelp ? _getHelp : null,
                              )),
                      tail: _buildWebsiteSections(context),
                    ),
                  ),
                ),
              ]),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildBottomSheet(context),
              ),
            ]),
          ),
        );
      }),
    );
  }

  /// Figma E1's six fact tiles; each opens the old page's popup with more.
  List<EventFact> _facts(BuildContext context, bool online) {
    final at = eventDateTime;
    // Figma E2: an event over two days or more says "Dates", start – end.
    final end = at != null && duration != null
        ? at.add(Duration(minutes: (duration! * 60).round()))
        : null;
    final dates = at == null ? null : (end == null ? eventTileDate(at) : eventTileDates(at, end));
    final days = at != null && end != null && dates != eventTileDate(at);
    return [
      // Owner Q2 (9 Dec): the Date tile adds the event to the calendar; the
      // app bar keeps only Share and Save, as in Figma.
      if (at != null && !_eventEnded)
        EventFact('🗓️', days ? 'Dates' : 'Date', dates!,
            onTap: _addToCalendar, tapLabel: 'Add to calendar')
      else
        EventFact('🗓️', days ? 'Dates' : 'Date', dates ?? 'To be announced',
            onTap: () => _showDatePopup(context)),
      EventFact('🕑', 'Time', at == null ? '—' : eventTileTime(at),
          onTap: () => _showTimePopup(context)),
      // No price on an iPhone for an event it doesn't sell: a price reads as
      // an offer.
      if (_sellable)
        EventFact(
            '💰',
            // Figma: E1's free event says "Registration fee", E2's paid one "Fee".
            hasFee == true ? 'Fee' : 'Registration fee',
            (_ticketing?.types.length ?? 0) > 1
                ? _ticketing!.priceRange!
                : hasFee == true
                    ? '₹$regFee'
                    : 'Free',
            onTap: () => _showFeePopup(context)),
      EventFact('⏳', 'Duration', duration == null ? '—' : hoursLabel(duration!),
          onTap: () => _showDurationPopup(context)),
      EventFact(online ? '💻' : '📍', online ? 'Where' : 'Location',
          online ? 'Online' : (locationName ?? 'To be announced'),
          onTap: () => _showLocationPopup(context)),
      if (hasPrize == true)
        EventFact('🏆', 'Prize pool', '₹${NumberFormat.decimalPattern('en_IN').format(prizeAmount ?? 0)}',
            onTap: () => _showPrizePopup(context)),
    ];
  }

  /// A sheet with a section the body only names (the full agenda, every
  /// speaker, the guidelines, the organiser's contact).
  Future<void> _showSheet(BuildContext context, String title, Widget child) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.moa.bg,
        builder: (sheet) => MoaThemeScope(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.7,
            maxChildSize: 0.95,
            builder: (_, scroll) => ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Text(title.toUpperCase(),
                    style: MoaType.sectionTitle.copyWith(color: sheet.moa.ink)),
                const SizedBox(height: 12),
                child,
              ],
            ),
          ),
        ),
      );

  /// The followed clubs Home already reads say whether the person follows
  /// the host; null (no button) for a club without an id.
  String? _followLabel(int clubId) {
    if (clubId <= 0) return null;
    final followed = ref.watch(followedClubsProvider).valueOrNull;
    final following = _followingNow ??
        (followed?.any((club) => club.id == clubId) ?? false);
    return following ? 'Following' : 'Follow';
  }

  /// This visit's own follow taps, ahead of the followed list.
  bool? _followingNow;

  Future<void> _toggleFollow(int clubId) async {
    if (clubId <= 0) return;
    if (!await ensureSignedInFor(context, ref,
            reason: 'Sign in to follow this club.') ||
        !mounted) {
      return;
    }
    final was = _followLabel(clubId) == 'Following';
    setState(() => _followingNow = !was);
    try {
      final service = ApiClubFollowService();
      if (was) {
        await service.unfollow(clubId);
      } else {
        await service.follow(clubId);
      }
      ref.invalidate(followedClubsProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() => _followingNow = was);
      showToast(context, "Couldn't update the follow. Try again.");
    }
  }

  /// Save or unsave (batch 4 item 6). A server without saved events hides
  /// the bookmark (the provider reads null).
  Future<void> _toggleSaved(bool saved) async {
    final id = _eventId;
    if (id == null) return;
    final repo = ref.read(savedEventsRepositoryProvider);
    try {
      if (saved) {
        await repo.unsave(id);
      } else {
        await repo.save(id);
      }
      ref.invalidate(eventSavedProvider(id));
      if (mounted) showToast(context, saved ? 'Removed from saved' : 'Saved');
    } catch (e) {
      if (!mounted) return;
      showToast(
          context,
          errorCodeOf(e) == 'TOO_MANY_SAVED'
              ? 'You have saved 1,000 events. Remove some to save more.'
              : "Couldn't save the event. Try again.");
    }
  }

  /// The page's own sections Figma's E1 has no place for, in their old
  /// order, between the facts and About.
  List<Widget> _sectionsAfterFacts(BuildContext context) {
    return [
      if (_cohosts.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: HostedByLine(
              key: const ValueKey('event-title-cohosted'),
              host: _host,
              cohosts: _cohosts,
              onOpen: _openClub),
        ),
      // The club's "High demand" label.
      if (_showsHighDemand)
        const Padding(
          padding: EdgeInsets.only(top: 20),
          child: Align(alignment: Alignment.centerLeft, child: HighDemandChip()),
        ),
      // People Like You: the way in while checked in, a word on the day
      // before that; nothing otherwise.
      PeopleLikeYouCard(
        eventId: _eventId,
        eventName: name,
        status: _status,
        networking: _networking,
        startsAt: eventDateTime,
        durationHours: duration,
        revoked: _ticketRevoked,
      ),
      // At the venue: My QR, and saving the people met here.
      AtEventQrRow(
        eventId: _eventId,
        status: _status,
        startsAt: eventDateTime,
        durationHours: duration,
        revoked: _ticketRevoked,
      ),
      ..._legacySections(context),
    ];
  }

  /// The attended notes, feedback, live strip, quest, team, ticket types,
  /// store and rating (unchanged until their own passes).
  List<Widget> _legacySections(BuildContext context) {
    return [
            // ========== ATTENDED SECTION (before description) ==========
            if (isAttended) ...[
              // 1. Congrats message (grey box)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Congrats on crushing it! 🎉 You\'ve successfully attended the event',
                  style: TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(height: 12),

              // 2. Position highlight (yellow/amber box - only if position available)
              if (userPosition != null && userPosition! > 0) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '🏆 Woohoo! You nailed it! Secured an impressive ${_getOrdinalPosition(userPosition!)} position${positionLabel != null ? ' in the $positionLabel' : ''}.',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 3. Downloads section (blue box - only if downloads available)
              if (downloads.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📁 Grab the files from the session here!',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      ...downloads.map((download) => InkWell(
                            onTap: () async {
                              final Uri url = Uri.parse(download.url);
                              await openExternally(url);
                            },
                            child: Text(
                              download.name.isEmpty
                                  ? 'Download now'
                                  : download.name,
                              style: TextStyle(
                                fontSize: 14,
                                color: Theme.of(context).primaryColor,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ] else ...[
                const SizedBox(height: 4),
              ],

            ],

            // ========== FEEDBACK (after attending) ==========
            if (isAttended)
              FeedbackEntryCard(
                clubName: club?.name,
                onOpen: feedbackUrl == null ? null : _openFeedback,
              ),

            // ========== THE LIVE ROOM (while something is up) ==========
            if (live.isActive) _buildLiveStrip(context),

            // ========== THE QUEST (an event that runs one) ==========
            // Its tasks, the guest's progress and rewards; nothing for an
            // event without one, or with it switched off.
            if (_cancellation == null)
              QuestCard(
                eventId: _eventId,
                eventName: name,
                onOpenTicket:
                    isRegistered && !awaitingPayment && !_ticketRevoked
                        ? _openTicket
                        : null,
              ),

            // ========== YOUR TEAM (an event with a competition) ==========
            if ((isRegistered || isAttended) &&
                !awaitingPayment &&
                _eventId != null &&
                (ref.watch(competitionEnabledProvider(_eventId!)).valueOrNull ??
                    false))
              CompetitionEntryCard(onTap: _openCompetition),

            // ========== TICKETS (an event selling several types) ==========
            if (_cancellation == null &&
                _sellable &&
                (_ticketing?.types.length ?? 0) > 1) ...[
              TicketTypesList(
                types: _tickets!.types,
                // None on an event whose club reviews every registration.
                onJoinWaitlist: isRegistered || _requiresApproval
                    ? null
                    : (type) => _joinWaitlist(type: type),
              ),
              const SizedBox(height: 8),
            ],

            // ========== ON SALE WITH THE TICKET ==========
            // Bought with the ticket, so not offered where the ticket isn't.
            if (catalog.hasAnything && _sellable) _buildStoreSection(context),

            // ========== RATE AND RATING SECTION (only for attended) ==========
            if (isAttended) ...[
              // Rate the Event button (only if not rated yet)
              if (userRating == null || userRating == 0) ...[
                OutlinedButton(
                  onPressed: () async {
                    if (await ensureSignedInFor(context, ref,
                            reason: 'Sign in to rate this event.') &&
                        context.mounted) {
                      _showRatingDialog(context);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    side: const BorderSide(color: Colors.black),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Rate the Event',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Rating display section (if event has ratings)
              if (rating != null && rating! > 0) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left side: Stars and rating
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RatingStars(
                          rating: rating!,
                          size: 20,
                          alignment: MainAxisAlignment.start,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          // Rating is already 0-5 scale, display directly
                          '${rating!.toStringAsFixed(1)} RATED',
                          style: const TextStyle(
                            fontSize: 20,
                            fontFamily: 'BebasNeue',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Rated by $totalRating Participants',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ],

    ];
  }

  /// Builds the bottom sheet based on event status
  Widget _buildBottomSheet(BuildContext context) {
    // Called off: nothing to register, pay or show at the door.
    if (_cancellation != null) return _buildCancelledBottomSheet(context);

    // Priority 1: they attended, or hold a certificate without having
    // checked in (a speaker the organiser issued one to).
    if (isAttended || hasCertificate) {
      return _buildCertificateBottomSheet(context);
    }

    // Priority 2: Registered for a paid event and not paid: no ticket yet.
    if (awaitingPayment) {
      return _buildFinishPaymentBottomSheet(context);
    }

    // Priority 3: Check if user is registered (upcoming event they registered for)
    if (isRegistered) {
      return _buildTicketBottomSheet(context);
    }

    // Default: Show registration UI
    return _buildRegistrationBottomSheet(context);
  }

  /// A cancelled event: one line, no button that does anything. The notice
  /// on the page says why and what happens to a payment.
  Widget _buildCancelledBottomSheet(BuildContext context) {
    return Container(
      key: const ValueKey('event-cancelled-sheet'),
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isRegistered && _paidTicket)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                EventCancellation.refundNote,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: null,
              child: Text('EVENT CANCELLED'),
            ),
          ),
        ],
      ),
    );
  }

  /// Whether the event is over: an unpaid registration can be paid for after
  /// the registration deadline, but not once the event has ended.
  bool get _eventEnded {
    final start = eventDateTime;
    if (start == null) return false;
    return start.add(hoursToDuration(duration ?? 0)).isBefore(DateTime.now());
  }

  /// Bottom sheet for a registration still waiting for its payment.
  ///
  /// The registration deadline doesn't stop it: an existing registration
  /// can be paid for until the event ends. Closed is shown only once the
  /// server has refused the payment.
  Widget _buildFinishPaymentBottomSheet(BuildContext context) {
    if (!_sellable) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 26),
        child: const IosSaleBlockedNotice(),
      );
    }
    final String banner;
    final String? blocked;
    if (_confirmingPayment) {
      return _buildConfirmingPaymentSheet();
    }
    if (_paymentClosed) {
      banner = 'Registration closed before your payment went through';
      blocked = 'REGISTRATION CLOSED';
    } else if (_eventEnded) {
      banner = 'This event ended before your payment went through';
      blocked = 'EVENT ENDED';
    } else {
      banner = 'Registered — finish the payment to get your ticket';
      blocked = null;
    }
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              banner,
              textAlign: TextAlign.left,
              style: const TextStyle(
                fontWeight: FontWeight.normal,
                fontSize: 12,
                color: Color(0xFF8A4B00),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: Pressable(
              enabled: !_paying && blocked == null,
              child: FilledButton(
                onPressed: (_paying || blocked != null) ? null : _finishPayment,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2C333D),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _paying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: AppSpinner(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(blocked ?? 'FINISH PAYMENT'),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  /// A payment Razorpay took and the server hasn't confirmed yet: what is
  /// happening, and a way to read the registration again -- not to pay.
  Widget _buildConfirmingPaymentSheet() {
    return Container(
      key: IndividualEventPage.confirmingPaymentKey,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FE),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              paymentConfirmingMessage,
              style: TextStyle(fontSize: 12, color: Color(0xFF1E3A8A)),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: IndividualEventPage.checkPaymentKey,
              onPressed: _checkingPayment ? null : _checkPayment,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2C333D),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _checkingPayment
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: AppSpinner(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('CHECK PAYMENT'),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  bool _checkingPayment = false;

  /// "Check payment": the event read again. Paid now, the ticket shows;
  /// not yet, it says so.
  Future<void> _checkPayment() async {
    setState(() => _checkingPayment = true);
    try {
      await _fetchData();
    } finally {
      if (mounted) setState(() => _checkingPayment = false);
    }
    if (!mounted || !awaitingPayment) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(paymentConfirmingMessage)),
    );
  }

  /// What the register button can do now: from the website API's status
  /// and seats when it has them, else from the dates (the countdown's own
  /// "closed" included).
  RegisterState get _registerState {
    final page = _page;
    final state = registerStateFor(
      now: DateTime.now(),
      phase: page?.phase,
      registrationOpen: page?.registrationOpen,
      capacity: page?.capacity,
      seatsLeft: page?.seatsLeft,
      regOpensAt: page?.regOpensAt ?? regStartDate,
      regClosesAt: page?.regClosesAt ?? regEndDate,
      startsAt: eventDateTime,
      endsAt: page?.endsAt ??
          eventDateTime?.add(hoursToDuration(duration ?? 0)),
    );
    // The countdown reached nought while the page was open.
    if (registrationClosed && state.canRegister) {
      return const RegisterState(
          kind: RegisterKind.closed, label: 'REGISTRATION CLOSED');
    }
    return state;
  }

  /// Bottom sheet for registration state: the countdown or a note, the
  /// seats, and the one button -- or, on an iPhone, for a paid online
  /// event, the line saying it isn't sold here, with no price and no button.
  Widget _buildRegistrationBottomSheet(BuildContext context) {
    final state = _registerState;
    final page = _page;
    final showCountdown =
        state.canRegister && !registrationClosed && regEndDate != null;
    final showMeter = page != null &&
        showsSeatsMeter(
            kind: state.kind,
            capacity: page.capacity,
            applied: page.appliedCount);
    // The waiting list: the person's places in line, and whether one can
    // be joined (a sold-out type with its list open). Never on an event
    // whose club reviews every registration ([_tickets]).
    final ticketing = _tickets;
    final places = ticketing?.openPlaces ?? const <WaitlistEntry>[];
    final canWait = (ticketing?.canJoinWaitlist ?? false) &&
        state.kind != RegisterKind.ended;
    // Nothing left to buy, and the list is open: the button joins it.
    final joinInstead =
        canWait && ((ticketing?.soldOut ?? false) || !state.canRegister);
    final VoidCallback? onPressed;
    var label = isLoading ? 'LOADING...' : state.label;
    if (isLoading) {
      onPressed = null;
    } else if (places.isNotEmpty && (joinInstead || !state.canRegister)) {
      onPressed = null;
      label = "YOU'RE ON THE WAITING LIST";
    } else if (joinInstead) {
      onPressed = _joinWaitlist;
      label = 'Join waitlist';
    } else if (state.canRegister) {
      onPressed = _openRegistrationForm;
    } else if (state.kind == RegisterKind.live) {
      onPressed = _openLiveRoom;
    } else {
      onPressed = null;
    }
    // The club reviews every registration: the button registers as on any
    // event, with a word on how it works -- or opens their registration.
    final approval = isLoading
        ? null
        : _approvalButton(
            registering: places.isEmpty && !joinInstead && state.canRegister);
    // A registration of theirs decides the button, even when it can't be
    // opened.
    final VoidCallback? pressed = approval == null
        ? onPressed
        : approval.request != null
            ? approval.onPressed
            : approval.onPressed ?? onPressed;
    if (approval?.label case final said?) label = said;
    // Some types on sale, another sold out with its list open: both.
    final alsoJoin =
        canWait && !joinInstead && places.isEmpty && approval?.request == null;
    final c = context.moa;
    final notes = <Widget>[
      if (approval != null)
        SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (approval.title case final title?)
                Text(title,
                    key: IndividualEventPage.approvalTitleKey,
                    style: MoaType.bodyStrong.copyWith(color: c.ink)),
              Text(approval.note,
                  key: IndividualEventPage.approvalNoteKey,
                  style: MoaType.small.copyWith(color: c.muted)),
              if (approval.quote case final quote?)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(quote,
                      key: IndividualEventPage.approvalQuoteKey,
                      style: MoaType.small.copyWith(
                          fontStyle: FontStyle.italic, color: c.muted)),
                ),
            ],
          ),
        ),
      if (state.note != null)
        SizedBox(
          width: double.infinity,
          child: Text(
            state.note!,
            key: const ValueKey('register-note'),
            style: MoaType.small.copyWith(
                fontWeight: state.urgent ? FontWeight.w600 : FontWeight.normal,
                color: state.urgent ? c.vfBadInk : c.muted),
          ),
        ),
      if (places.isNotEmpty)
        WaitlistPlacesCard(
          places: places,
          leaving: _leavingWaitlist,
          onLeave: _leaveWaitlist,
        ),
      // Seats as a meter where there's no deadline strip to carry them.
      if (showMeter && !joinInstead && !showCountdown)
        SeatsMeter(
          going: page.going,
          capacity: page.capacity,
          seatsLeft: page.seatsLeft,
          confirmsEach: _requiresApproval,
          clubName: page.club?.name ?? club?.name,
          applied: page.appliedCount,
        ),
    ];
    // An iPhone that doesn't sell this event: only the notice.
    if (!_sellable) {
      // Figma E2 draws "Pay on web" here; the owner's 3.1.3(d) decision
      // (no link to buy elsewhere) stands until they say otherwise, so the
      // bar keeps only the note (open question, PROGRESS.md).
      return MoaEventActionBar(above: [
        Text(iosOnlineSaleBlockedMessage,
            key: IosSaleBlockedNotice.noticeKey,
            style: MoaType.postByline.copyWith(color: c.muted)),
      ]);
    }
    final cap = page?.capacity;
    final left = page?.seatsLeft;
    // E10: sold out, the list open and not in it yet: the red strip says
    // how many wait and where they'd stand.
    final waitStrip = joinInstead && places.isEmpty && !isLoading;
    final waiting = ticketing?.waitingCount;
    final next = ticketing?.nextPosition;
    return MoaEventActionBar(
      deadline: !waitStrip
          ? null
          : waiting == null
              ? 'Sold out · waiting list open'
              : 'Sold out · $waiting ${waiting == 1 ? 'person' : 'people'} on the waitlist',
      deadlineTrailing: waitStrip
          ? (next == null ? null : 'You’d be #$next')
          : showCountdown && cap != null && left != null
              ? '$left of $cap left'
              : null,
      deadlineLabel: showCountdown && !waitStrip
          ? RegistrationCountdown(
              closesAt: regEndDate!,
              onClosed: _onRegistrationClosed,
              short: true,
            )
          : null,

      price: (_ticketing?.types.length ?? 0) > 1
          ? _ticketing!.priceRange!
          : hasFee == true
              ? '₹$regFee'
              : 'Free',
      priceNote: waitStrip
          ? '0 spots left'
          : cap == null
              ? null
              : '$cap spots',
      label: label,
      onPressed: pressed,
      buttonKey: const ValueKey('event-register-button'),
      above: notes,
      below: [
        if (alsoJoin && !isLoading)
          TextButton(
            key: const ValueKey('event-also-waitlist'),
            onPressed: _joinWaitlist,
            child: Text('Or join the waiting list for a sold-out ticket',
                style: MoaType.small.copyWith(color: c.ink)),
          ),
      ],
    );
  }

  /// E10 "How the waitlist works", under the club: every ticket sold out,
  /// its list open, and the person not in it yet.
  Widget? _waitlistCard() {
    final t = _tickets;
    if (t == null || !t.canJoinWaitlist || !t.soldOut) return null;
    if (t.openPlaces.isNotEmpty || _eventEnded) return null;
    final hours = t.offerHours;
    return MoaWaitlistCard(
      key: const ValueKey('event-waitlist-card'),
      points: [
        'If someone cancels, spots go out in waitlist order.',
        'We notify you and hold the spot for $hours ${hours == 1 ? 'hour' : 'hours'}.',
        'Nothing to pay until you accept the spot.',
      ],
    );
  }

  /// The register button on an event whose club reviews every
  /// registration; null for any other event, or when the button doesn't
  /// register now ([registering]) and there is no registration of theirs to
  /// open.
  ///
  /// With a registration of theirs still open -- the event's
  /// `viewer_request`, or, from a server without it,
  /// `/registration-requests/mine` -- it says "Your registration is under
  /// review" (or confirmed, to pay) and the button opens it.
  ///
  /// With none open but an earlier one -- `viewer_last_request`, or My
  /// events' list -- it says what became of it ([lastRegistrationNotice]):
  /// one the club declined says so, with the club's note, and the button
  /// opens it ("SEE DETAILS"), never the form; one they cancelled, or that
  /// expired, says so over the usual button.
  ///
  /// Otherwise the button registers as on any event ([label] null keeps its
  /// word), with a note on how the club reviews.
  ({
    String? title,
    String? label,
    String note,
    String? quote,
    VoidCallback? onPressed,
    RegistrationRequest? request,
  })? _approvalButton({required bool registering}) {
    if (!_requiresApproval || isRegistered || _cancellation != null) {
      return null;
    }
    final clubName = (_page?.club?.name ?? club?.name)?.trim();
    final named = clubName != null && clubName.isNotEmpty;
    final who = named ? clubName : 'The club';
    final mine = _viewerRequest;
    if (mine != null) {
      final confirmed = mine.status == RequestStatus.approved;
      final route = mine.route;
      // What to pay, and by when: the event's `viewer_request` doesn't
      // say; My events' list may.
      final pay = mine.pay ?? _listedPay(mine);
      final amount = pay == null || pay.amount <= 0
          ? null
          : formatRupees(pay.amount);
      final by = pay?.payBy;
      return (
        title: confirmed
            ? 'Your registration is confirmed'
            : 'Your registration is under review',
        // Without its link (none sent), the button only says where it
        // stands.
        label: route == null
            ? confirmed
                ? 'CONFIRMED'
                : 'UNDER REVIEW'
            : confirmed
                ? amount == null
                    ? 'PAY NOW'
                    : 'PAY $amount'
                : 'SEE YOUR REGISTRATION',
        note: confirmed
            ? 'Pay${amount == null ? '' : ' $amount'}'
                '${by == null ? '' : ' by ${requestMoment(by)}'} to get your '
                'ticket.'
            : '$who reviews every registration. If yours is confirmed, your '
                'ticket will come by email.',
        quote: null,
        onPressed: route == null ? null : () => _openRequest(route, mine),
        request: mine,
      );
    }
    final last = _lastRequest;
    final route = last?.route;
    final said = last == null
        ? null
        : lastRegistrationNotice(last,
            clubName: clubName, hasLink: route != null);
    if (last != null && said != null) {
      // They can't register again: the button opens the registration (what
      // happened, when, the club's note), never the form.
      if (!said.canRegister) {
        return (
          title: said.title,
          label: said.label,
          note: said.note,
          quote: said.quote,
          onPressed: route == null ? null : () => _openRequest(route, last),
          request: last,
        );
      }
      // They may: the usual button, under a word on what became of it.
      return (
        title: said.title,
        label: null,
        note: said.note,
        quote: said.quote,
        onPressed: null,
        request: null,
      );
    }
    if (!registering) return null;
    return (
      title: null,
      label: null,
      note: reviewsEveryRegistrationNote(clubName),
      quote: null,
      onPressed: null,
      request: null,
    );
  }

  /// What My events' list says [mine] has to pay, when it lists the same
  /// registration: the event's `viewer_request` carries no amount.
  RequestPay? _listedPay(RegistrationRequest mine) {
    final listed = ref.watch(myRegistrationRequestsProvider).openFor(_eventId);
    if (listed == null) return null;
    final same = (mine.id.isNotEmpty && listed.id == mine.id) ||
        (mine.token != null && listed.token == mine.token);
    return same ? listed.pay : null;
  }

  /// The signed-in person's open registration for this event (under review,
  /// or confirmed and not paid): the event's own `viewer_request`, or
  /// -- from a server without it -- the one My events' list has. Null when
  /// signed out, or there is none. Read while building.
  RegistrationRequest? get _viewerRequest {
    if (!ref.watch(isAuthenticatedProvider)) return null;
    final ticketing = _ticketing;
    final RegistrationRequest? found;
    if (ticketing != null && ticketing.saysViewerRequest) {
      found = ticketing.viewerRequest;
    } else {
      found = ref.watch(myRegistrationRequestsProvider).openFor(_eventId);
    }
    if (found == null || found.hasTicket) return null;
    final open = found.status == RequestStatus.pending ||
        found.status == RequestStatus.approved;
    return open ? found : null;
  }

  /// With none open ([_viewerRequest]), the signed-in person's last
  /// registration for this event -- declined, cancelled, expired or closed:
  /// the event's `viewer_last_request`, or -- from a server without it --
  /// the one My events' list has ([MyRegistrationRequests.lastFor]). Null
  /// when signed out, or there is none. Read while building.
  RegistrationRequest? get _lastRequest {
    if (!ref.watch(isAuthenticatedProvider) || _viewerRequest != null) {
      return null;
    }
    final ticketing = _ticketing;
    final said = ticketing?.viewerRequest;
    final RegistrationRequest? found;
    if (said != null) {
      // A settled one where the open one is said: that one.
      found = said;
    } else if (ticketing != null && ticketing.saysViewerLastRequest) {
      found = ticketing.viewerLastRequest;
    } else {
      found = ref.watch(myRegistrationRequestsProvider).lastFor(_eventId);
    }
    if (found == null || found.hasTicket || found.isOpen) return null;
    return found;
  }

  /// Signed in, with a registration here (a ticket, one to pay for, one
  /// under review or one the club declined): MyOtherApp's help with it is
  /// offered under "Questions?". Read while building.
  bool get _canGetHelp =>
      ref.watch(isAuthenticatedProvider) &&
      (isRegistered ||
          awaitingPayment ||
          isAttended ||
          _viewerRequest != null ||
          _lastRequest != null);

  /// Contact us, about this event and its tickets (Help and support).
  void _getHelp() {
    final id = _eventId;
    context.push(Uri(path: SupportLocations.contact, queryParameters: {
      'topic': 'tickets',
      if (id != null && id > 0) 'event': '$id',
    }).toString());
  }

  /// The registration's screen; the event is read again after, since it may
  /// have been cancelled or paid there.
  Future<void> _openRequest(String route, RegistrationRequest request) async {
    await context.push(route, extra: {'request': request});
    if (mounted) await _fetchData();
  }

  /// Opens the ticket in the in-app viewer.
  void _openTicket() {
    final url = ticketUrl;
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ticket is being generated. Please check back later.'),
        ),
      );
      return;
    }
    // The ticket code from its address (the QR is drawn from it).
    final ticketId = ticketCodeFromUrl(url) ?? url;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TicketViewPage(
          ticketId: ticketId,
          eventName: name ?? 'Event',
          eventDateTime: eventDateTime,
          locationName: locationName,
          durationHours: duration,
          ticketUrl: url,
          revoked: _ticketRevoked,
          eventId: _eventId,
        ),
      ),
    );
  }

  /// Bottom sheet for ticket state (registered but event not over)
  Widget _buildTicketBottomSheet(BuildContext context) {
    final revoked = _ticketRevoked;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Yellow banner - same style as countdown
          Container(
            width: double.infinity,
            height: 25,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: revoked ? const Color(0xFFEEEEEE) : const Color(0xFFFFF9C4),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              revoked
                  ? 'Your ticket was revoked by the organiser'
                  : 'Registered and Generated Ticket',
              textAlign: TextAlign.left,
              style: TextStyle(
                fontWeight: FontWeight.normal,
                fontSize: 12,
                color: revoked ? const Color(0xFF424242) : const Color(0xFF5D4037),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: Pressable(
              child: FilledButton(
                onPressed: _openTicket,
                style: FilledButton.styleFrom(
                  backgroundColor:
                      revoked ? Colors.grey.shade600 : const Color(0xFF2C333D),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(revoked ? 'TICKET REVOKED' : 'VIEW TICKET'),
              ),
            ),
          ),
          if (_liveRoomOpen) _liveRoomButton(),
          _gameButtons(),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  /// The bottom sheet for an event this person attended.
  ///
  /// The certificate decides what it offers, and only the certificate
  /// does: the organiser issues one, to whoever they choose, and most
  /// events issue none at all. Attending is the news either way, so all
  /// three read as "Attended"; what differs is what can be done about the
  /// certificate -- open it, or be told plainly who it waits on.
  ///
  /// This sheet used to be chosen by `is_attended` alone. A guest who
  /// checked in at an event that issued nothing was told their certificate
  /// was generated and handed a VIEW CERTIFICATE button, which answered
  /// "Certificate is being generated. Please check back later." for ever.
  Widget _buildCertificateBottomSheet(BuildContext context) {
    // Issued, not revoked, and its id is in hand: there is a certificate
    // to open. Without an id there is nothing to open, so it reads as a
    // certificate still to come rather than a button that goes nowhere.
    final location = certificateLocationFor(certificateUrl);
    final open = hasCertificate && location != null;
    final revoked = certificateRevoked && !hasCertificate;
    return Container(
      key: const ValueKey('event-certificate-sheet'),
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Green banner - same style as countdown
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              open ? 'Attended and Certificate Issued' : 'Attended',
              textAlign: TextAlign.left,
              style: const TextStyle(
                fontWeight: FontWeight.normal,
                fontSize: 12,
                color: Color(0xFF2E7D32),
              ),
            ),
          ),
          if (!open) ...[
            const SizedBox(height: 10),
            Text(
              revoked
                  ? EventCard.revokedCertificateNote
                  : EventCard.pendingCertificateNote,
              key: revoked
                  ? EventCard.revokedCertificateNoteKey
                  : EventCard.pendingCertificateNoteKey,
              style: const TextStyle(fontSize: 13, color: Color(0xFF5F6368)),
            ),
          ],
          if (open) ...[
            const SizedBox(height: 16),
            Pressable(
              child: FilledButton(
                onPressed: () {
                  // The certificate inside the app, as the club designed it
                  // and saved for offline -- not the website's page, which
                  // draws one stand-in design for every club.
                  context.push(location);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2C333D),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('VIEW CERTIFICATE'),
              ),
            ),
          ],
          if (_liveRoomOpen) _liveRoomButton(),
          _gameButtons(),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}


// A simple bullet-list widget.
class BulletList extends StatelessWidget {
  final List<String> items;
  const BulletList(this.items, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items
          .map(
            (item) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• ', style: TextStyle(fontSize: 16)),
                Expanded(
                    child: Text(item, style: const TextStyle(fontSize: 14))),
              ],
            ),
          )
          .toList(),
    );
  }
}

