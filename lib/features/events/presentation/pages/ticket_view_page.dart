import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/events/presentation/redesign/ticket_screen_view.dart';
import 'package:finnet/features/events/presentation/redesign/online_join_card.dart';
import 'package:finnet/features/events/domain/online_join.dart';
import 'package:finnet/shared/widgets/event_poster_image.dart';
import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/core/cache/api_cache_interceptor.dart';
import 'package:finnet/core/cache/document_cache.dart';
import 'package:finnet/core/network/network_status.dart';
import 'package:finnet/features/events/data/ticket_images.dart';
import 'package:finnet/features/events/domain/missing_answers.dart';
import 'package:finnet/features/events/domain/ticketing.dart';
import 'package:finnet/features/events/presentation/widgets/answers_needed_note.dart';
import 'package:finnet/features/events/presentation/widgets/ticketing/cancelled_notice.dart';
import 'package:finnet/features/events/domain/event_page_rules.dart';
import 'package:finnet/features/events/domain/registration_status.dart';
import 'package:finnet/features/events/presentation/providers/event_page_provider.dart';
import 'package:finnet/features/events/presentation/utils/event_calendar.dart';
import 'package:finnet/features/events/presentation/utils/event_errors.dart';
import 'package:finnet/features/games/presentation/game_play_buttons.dart';
import 'package:finnet/features/quests/presentation/widgets/quest_card.dart';
import 'package:finnet/shared/utils/external_links.dart';
import 'package:finnet/shared/widgets/app_network_image.dart';
import 'package:apple_passkit/apple_passkit.dart';
import 'package:finnet/core/config/app_config.dart';
import 'package:finnet/shared/motion.dart';
import 'package:finnet/shared/utils/share_origin.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/app_share_button.dart';

/// Premium ticket page with stunning glow effects and Apple Wallet-like design.
class TicketViewPage extends StatefulWidget {
  final String ticketId;
  final String eventName;
  final DateTime? eventDateTime;
  final String? locationName;
  final double? durationHours;
  final String? ticketUrl;
  final String? ticketHolderName;
  final String? ticketType;
  final String? posterUrl;

  /// Whether the app can reach the server; defaults to
  /// [NetworkStatus.instance]. Offline, the ticket is the club's design as
  /// kept on the phone ([images]) -- or, if it was never fetched, the drawn
  /// card with its QR made on the phone from [ticketId] -- with a note that
  /// it is the saved ticket.
  final NetworkStatus? networkStatus;

  /// Where the club's design of the ticket is kept; defaults to
  /// [TicketImages.instance].
  final TicketImages? images;

  /// The organiser revoked this ticket. The screen says so instead of
  /// showing a QR -- online or offline -- and offers nothing to download,
  /// share or add to a wallet: the door would refuse it.
  ///
  /// Known in advance from the list of registrations (`ticket_revoked`), from
  /// the ticket's own details, or from the card that opened this. Not knowing
  /// it is not the same as knowing it is fine: the server refusing the
  /// ticket's picture as revoked (410, `TICKET_REVOKED`) turns the screen to
  /// the same state, which is the only way a ticket opened from a push, a
  /// deep link or an email ever learns of it.
  final bool revoked;

  /// The event's id, when known: an event that runs a competition gets
  /// "Your team" here, as the website's ticket has.
  final int? eventId;

  /// The club called the event off: the screen says so, with its reason,
  /// instead of a ticket that won't get anyone in.
  final EventCancellation? cancellation;

  /// It was paid for: a cancelled event's refund is under way.
  final bool paid;

  /// The club asked for details its sign-up form didn't have: "2 details
  /// needed · Add them", above the ticket, which is valid either way.
  final AnswersNeeded? answersNeeded;

  /// "Cancel my ticket" in the ⋮ menu (T6), when the ticket can be given
  /// back; null hides it.
  final VoidCallback? onGiveBack;

  /// Why "Cancel my ticket" is greyed out in the ⋮ menu (batch 10
  /// `cancel_refusal`, e.g. a transferred paid ticket: "The organiser can
  /// cancel it for you"); null hides the row when [onGiveBack] is null.
  final String? giveBackBlocked;

  /// "Transfer ticket" in the ⋮ menu (batch 14); null hides it.
  final VoidCallback? onTransfer;

  /// An online event's join link for the holder (batch 17), from 15
  /// minutes before the start.
  final OnlineJoin? onlineJoin;

  /// Read the ticket again (its join link opens at [OnlineJoin.opensAt]).
  final VoidCallback? onJoinDue;

  /// "Early bird": [ticketType] under the club's design, which may not
  /// print it.
  static const ticketTypeKey = ValueKey('ticket-type');

  static const revokedKey = ValueKey('ticket-revoked');
  static const revokedMessage = 'This ticket was revoked by the organiser';

  /// The drawn card's QR, keyed by what it encodes.
  static Key qrKeyFor(String data) => ValueKey('ticket-qr:$data');

  /// The club's design, rendered by the server (fresh or kept).
  static const renderedKey = ValueKey('ticket-rendered');

  /// Asking the server again over the kept design.
  static const refreshingKey = ValueKey('ticket-refreshing');

  /// The app bar's share button.
  static const shareKey = ValueKey('ticket-share');

  /// The note shown while offline.
  static const offlineNoticeKey = ValueKey('ticket-offline-notice');
  static const offlineNotice = 'Offline — showing your saved ticket';

  /// "Your team and submission", for an event with a competition.
  static const teamKey = ValueKey('ticket-your-team');

  static const walletKey = ValueKey('ticket-wallet');
  static const downloadKey = ValueKey('ticket-download');
  static const calendarKey = ValueKey('ticket-calendar');
  static const moreKey = ValueKey('ticket-more');
  static const giveBackKey = ValueKey('ticket-give-back');
  static const transferKey = ValueKey('ticket-transfer');
  static const joinKey = ValueKey('ticket-join-online');

  const TicketViewPage({
    super.key,
    required this.ticketId,
    required this.eventName,
    this.eventDateTime,
    this.locationName,
    this.durationHours,
    this.ticketUrl,
    this.ticketHolderName,
    this.ticketType,
    this.posterUrl,
    this.networkStatus,
    this.images,
    this.revoked = false,
    this.eventId,
    this.cancellation,
    this.paid = false,
    this.answersNeeded,
    this.onGiveBack,
    this.giveBackBlocked,
    this.onTransfer,
    this.onlineJoin,
    this.onJoinDue,
  });

  @override
  State<TicketViewPage> createState() => _TicketViewPageState();
}

class _TicketViewPageState extends State<TicketViewPage>
    with TickerProviderStateMixin {
  bool _isDownloading = false;
  bool _isAddingToWallet = false;

  /// The ticket as the club designed it, rendered by the server.
  ///
  /// This screen used to draw its own ticket -- a hardcoded card in the
  /// app's colours with its own QR -- so an attendee saw one design here
  /// and a different one in the PDF they downloaded. The image is the same
  /// template, payload and engine as the PDF. The copy kept on the phone
  /// is shown at once, and offline; null until one is there. When none was
  /// ever fetched and none can be, the drawn card below is the fallback, so
  /// the QR is always there to scan.
  Uint8List? _ticketImage;
  bool _ticketImageFailed = false;

  /// The server is being asked again, over the kept design: a slow render
  /// shows a spinner on it, not the drawn card.
  bool _refreshing = false;

  /// No server to ask: the kept design (or the drawn card), and a note.
  bool _offline = false;

  /// The server refused this ticket's picture because it is revoked (410,
  /// `TICKET_REVOKED`), though whoever built this screen did not know.
  ///
  /// This is the only way a ticket opened from a push, a deep link or an
  /// email finds out: `revoked` reaches the screen from the list of
  /// registrations or the ticket's details, and neither was read on those
  /// routes. Without it the screen fell through to the card it draws itself,
  /// whose QR looks exactly like a working one.
  bool _revokedByServer = false;

  /// Revoked, however the screen came to know it.
  bool get _revoked => widget.revoked || _revokedByServer;

  /// No QR of any kind, and nothing to download, share or add to a wallet:
  /// revoked, or the event called off.
  bool get _void => _revoked || widget.cancellation != null;

  TicketImages get _images => widget.images ?? TicketImages.instance;
  late AnimationController _glowController;
  late AnimationController _pulseController;

  /// One pass of light across the ticket when it first appears.
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _shone = false;

  // Design colors inspired by app theme
  static const _accentYellow = Color(0xFFF9FFA1);
  static const _accentGreen = Color(0xFFB8FF9F);
  static const _cardDark = Color(0xFF141419);

  String get _ticketWebUrl {
    if (widget.ticketUrl != null && widget.ticketUrl!.isNotEmpty) {
      if (widget.ticketUrl!.startsWith('http')) return widget.ticketUrl!;
      if (widget.ticketUrl!.startsWith('/api/v1/events/tickets/')) {
        final id =
            widget.ticketUrl!.replaceFirst('/api/v1/events/tickets/', '');
        return '${AppConfig.publicSiteUrl}/tickets/$id';
      }
    }
    return '${AppConfig.publicSiteUrl}/tickets/${widget.ticketId}';
  }

  String get _formattedDate {
    if (widget.eventDateTime == null) return 'TBA';
    return DateFormat('MMM d, yyyy')
        .format(widget.eventDateTime!.toLocal())
        .toUpperCase();
  }

  String get _formattedTime {
    if (widget.eventDateTime == null) return 'TBA';
    return DateFormat('h:mm a').format(widget.eventDateTime!.toLocal());
  }

  @override
  void initState() {
    super.initState();
    if (widget.revoked) {
      // Revoked: no QR of any kind, so nothing to fetch -- and the design
      // kept from before it was revoked goes too.
      _ticketImageFailed = true;
      unawaited(_images.forget(widget.ticketId));
    } else if (widget.cancellation != null) {
      // Cancelled: nothing to show at a door that won't open.
      _ticketImageFailed = true;
    } else {
      _loadTicketImage();
    }
    _scheduleJoin();
    // Started (or held still) in didChangeDependencies, which can ask
    // whether the phone wants less motion.
    _glowController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
  }

  Timer? _joinTimer;

  /// When the join link opens within the next day, read the ticket again
  /// then, so the button shows without leaving the screen.
  void _scheduleJoin() {
    _joinTimer?.cancel();
    final at = widget.onlineJoin?.opensAt;
    if (widget.onJoinDue == null || widget.onlineJoin?.status != 'not_yet' || at == null) return;
    final wait = at.difference(DateTime.now());
    if (wait.isNegative || wait > const Duration(days: 1)) return;
    _joinTimer = Timer(wait + const Duration(seconds: 2), () => widget.onJoinDue?.call());
  }

  @override
  void didUpdateWidget(TicketViewPage old) {
    super.didUpdateWidget(old);
    if (widget.onlineJoin?.status != old.onlineJoin?.status || widget.onlineJoin?.opensAt != old.onlineJoin?.opensAt) {
      _scheduleJoin();
    }
    // The screen was built before its ticket was known to be revoked -- the
    // details of a ticket opened from a link arrive after the first frame --
    // so the kept picture and PDF are dropped now, as initState would have.
    if (widget.revoked && !old.revoked) {
      _ticketImage = null;
      _ticketImageFailed = true;
      unawaited(_images.forget(widget.ticketId));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The glow breathes -- unless the phone asks for less motion, when it
    // stays lit, half way.
    final still = reduceMotion(context);
    for (final controller in [_glowController, _pulseController]) {
      if (still) {
        controller
          ..stop()
          ..value = 0.5;
      } else if (!controller.isAnimating) {
        controller.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _joinTimer?.cancel();
    _glowController.dispose();
    _pulseController.dispose();
    _shine.dispose();
    super.dispose();
  }

  /// The kept design at once, then the server's (a 304 when unchanged).
  ///
  /// Known to be offline, the kept one alone -- no spinner waiting on a
  /// request that cannot succeed. A ticket the server now refuses (gone,
  /// not theirs) loses its kept design.
  Future<void> _loadTicketImage() async {
    final saved = await _images.saved(widget.ticketId);
    if (!mounted) return;
    final offline =
        (widget.networkStatus ?? NetworkStatus.instance).isOffline;
    setState(() {
      _ticketImage = saved;
      _offline = offline;
      _ticketImageFailed = offline && saved == null;
      _refreshing = !offline && saved != null;
    });
    if (offline) return;
    try {
      final fresh = await _images.fetch(widget.ticketId);
      // And its PDF, so Download and Share work with no network later.
      unawaited(_images.keepPdf(widget.ticketId));
      if (!mounted) return;
      setState(() {
        _ticketImage = fresh.bytes;
        _offline = !fresh.current;
        _refreshing = false;
      });
    } catch (e) {
      debugPrint('Ticket image unavailable: $e');
      final status = e is DioException ? e.response?.statusCode : null;
      final refused = status == 403 || status == 404 || status == 410;
      // Revoked: the server says so in as many words (410, TICKET_REVOKED).
      // The screen turns to the revoked state rather than to the drawn card,
      // whose QR the door would refuse. A plain 403 or 404 is not this.
      final revoked = isRevokedTicketRefusal(e);
      if (refused) await _images.forget(widget.ticketId);
      if (!mounted) return;
      setState(() {
        _refreshing = false;
        if (refused) _ticketImage = null;
        _revokedByServer = _revokedByServer || revoked;
        _ticketImageFailed = _ticketImage == null;
        _offline = !revoked &&
            e is DioException &&
            ApiCacheInterceptor.gotNoAnswer(e);
      });
    }
  }

  /// The ticket's PDF, from the copy kept on the phone when the server says
  /// it has not changed (or cannot be reached), else downloaded again.
  Future<SavedDocument> _ticketPdf() {
    return DocumentCache.instance.fetch(
      TicketImages.pdfPathFor(widget.ticketId),
      name: TicketImages.pdfNameFor(widget.ticketId),
    );
  }

  /// Nothing that carries the code leaves this screen once the ticket is
  /// void: the PDF, the share sheet and the Wallet pass all print the QR the
  /// door refuses. The buttons are off the screen then, so this is the guard
  /// for a tap already in flight when the server's refusal arrived -- and
  /// for the wallet sheet, which offers Share and Copy of its own.
  bool _refuseWhenVoid() {
    if (!_void) return false;
    _showErrorSnackBar(_revoked
        ? 'This ticket was revoked, so there is nothing to hand out.'
        : 'This event was called off, so there is nothing to hand out.');
    return true;
  }

  /// [error] was the server refusing a document because the ticket is
  /// revoked: turn the screen to the revoked state and drop what is kept on
  /// the phone. True when it was, so the caller says nothing else.
  ///
  /// The picture is asked for when the screen opens, but the PDF and the
  /// Wallet pass are asked for on a tap, which can be minutes later -- long
  /// enough for the organiser to have taken the ticket back in between.
  bool _noteRevoked(Object error) {
    if (!isRevokedTicketRefusal(error)) return false;
    unawaited(_images.forget(widget.ticketId));
    if (mounted) {
      setState(() {
        _revokedByServer = true;
        _ticketImage = null;
        _ticketImageFailed = true;
      });
    }
    return true;
  }

  Future<void> _downloadTicket() async {
    if (_refuseWhenVoid()) return;
    setState(() => _isDownloading = true);
    HapticFeedback.mediumImpact();

    try {
      final pdf = await _ticketPdf();
      HapticFeedback.heavyImpact();
      if (mounted) {
        _showSuccessSnackBar(
          pdf.current ? 'Ticket saved!' : 'Offline — this is your saved copy',
          () => OpenFilex.open(pdf.file.path),
        );
      }
    } catch (e) {
      debugPrint('Download error: $e');
      if (_noteRevoked(e)) return;
      if (mounted) _showErrorSnackBar('Download failed');
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _addToCalendar() async {
    HapticFeedback.lightImpact();
    final start = widget.eventDateTime;
    if (start == null) {
      _showErrorSnackBar('Event date not available');
      return;
    }
    final base = calendarEntryFor(
      name: widget.eventName,
      startsAt: start,
      durationHours: widget.durationHours,
      locationName: widget.locationName,
    )!;
    final entry = CalendarEntry(
      title: base.title,
      start: base.start,
      end: base.end,
      location: base.location,
      description: 'Ticket: ${widget.ticketId}\n$_ticketWebUrl',
    );
    // The phone's calendar; Google Calendar's page when no calendar app
    // takes it. Never throws.
    final outcome = await addToCalendar(entry,
        add: addWithCalendarApp, open: openExternally);
    if (outcome == CalendarOutcome.failed && mounted) {
      _showErrorSnackBar("Couldn't open your calendar");
    }
  }

  Future<void> _shareTicket() async {
    HapticFeedback.lightImpact();
    if (_refuseWhenVoid()) return;

    setState(() => _isDownloading = true);

    try {
      // The kept copy when it is current, or when there is no network; it
      // used to delete it and download again every time, so sharing a
      // ticket offline always failed.
      final filePath = (await _ticketPdf()).file.path;

      // Check mounted before accessing context after async gap
      if (!mounted) return;

      // Calculate share position origin (required for iPad, good practice for iOS)
      final box = context.findRenderObject() as RenderBox?;
      final shareOrigin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : const Rect.fromLTWH(0, 0, 100, 100); // Fallback

      // Share the PDF file
      final result = await Share.shareXFiles(
        [XFile(filePath, mimeType: 'application/pdf')],
        text: '🎟️ Here is my ticket for ${widget.eventName}!',
        sharePositionOrigin: anchoredShareOrigin(shareOrigin),
      );

      if (result.status == ShareResultStatus.dismissed) {
        debugPrint('Share dismissed');
      }
    } catch (e, stack) {
      debugPrint('Share error: $e');
      debugPrint('Stack trace: $stack');

      // Revoked between opening the screen and the tap: say so, and share
      // nothing -- not even the link, which is this same ticket.
      if (_noteRevoked(e)) return;

      // Only show error if it's NOT that weird rect error (which might actually be a success/dismiss on some versions)
      // or if we really failed.
      // The error "{{0, 0}, ...}" is likely a PlatformException with the rect as message.
      final errorStr = e.toString();
      if (!errorStr.contains('{{0, 0}')) {
        if (mounted) {
          _showErrorSnackBar(
              "Couldn't share the PDF, so here's the link to your ticket.");
        }
      }

      // Fallback to text sharing if mounted
      if (!mounted) return;

      final fallbackBox = context.findRenderObject() as RenderBox?;
      final fallbackOrigin = fallbackBox != null
          ? fallbackBox.localToGlobal(Offset.zero) & fallbackBox.size
          : null;

      await Share.share(
        '🎟️ ${widget.eventName}\n\n'
        '📅 $_formattedDate • $_formattedTime\n'
        '📍 ${widget.locationName ?? "TBA"}\n\n'
        '$_ticketWebUrl',
        sharePositionOrigin: anchoredShareOrigin(fallbackOrigin),
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _addToWallet() async {
    if (_refuseWhenVoid()) return;
    setState(() => _isAddingToWallet = true);
    HapticFeedback.mediumImpact();

    try {
      // Check if Apple Wallet is available (iOS only). The button isn't
      // shown anywhere else; this is a guard.
      if (!walletSupported) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Apple Wallet is only available on iOS')),
          );
        }
        return;
      }

      final walletPath = '/events/tickets/${widget.ticketId}/wallet.pkpass';
      debugPrint('🎫 [Wallet] Fetching pass from: $walletPath');

      // Download .pkpass file (auth header attached automatically)
      final response = await APIService.instance.dio.get(
        walletPath,
        options: Options(responseType: ResponseType.bytes),
      );

      debugPrint('🎫 [Wallet] Response status: ${response.statusCode}');
      final contentType = response.headers.value('content-type');
      debugPrint('🎫 [Wallet] Response content-type: $contentType');
      final bodyBytes = response.data as List<int>;
      debugPrint('🎫 [Wallet] Response body length: ${bodyBytes.length}');

      if (response.statusCode != 200) {
        throw Exception(
            'Failed to download wallet pass: ${response.statusCode}');
      }

      // Verify it's actually a pkpass file
      if (contentType != null && !contentType.contains('pkpass')) {
        debugPrint('🎫 [Wallet] Unexpected content type: $contentType');
      }

      // Use ApplePassKit to add to wallet natively
      final passKit = ApplePassKit();

      // Check if PassKit is available
      final isAvailable = await passKit.isPassLibraryAvailable();
      debugPrint('🎫 [Wallet] PassKit available: $isAvailable');

      if (!isAvailable) {
        if (mounted) _showWalletInfoDialog();
        return;
      }

      // Add pass to wallet using the native PKAddPassesViewController
      final Uint8List passData = Uint8List.fromList(bodyBytes);
      debugPrint('🎫 [Wallet] Adding pass with ${passData.length} bytes');

      await passKit.addPass(passData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pass added to Apple Wallet!')),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('🎫 [Wallet] Error: $e');
      debugPrint('🎫 [Wallet] Stack trace: $stackTrace');
      // The pass endpoint refuses a revoked ticket the same way the picture
      // does: no pass, and the screen says why.
      if (_noteRevoked(e)) return;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(readableError(
            e,
            fallback: "We couldn't add this ticket to Apple Wallet. Try again in a moment.",
          ))),
        );
      }
    } finally {
      if (mounted) setState(() => _isAddingToWallet = false);
    }
  }

  void _showWalletInfoDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _accentYellow.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.wallet, color: _accentYellow, size: 32),
            ),
            const SizedBox(height: 16),
            const Text(
              'Wallet Pass Coming Soon',
              style: TextStyle(
                fontFamily: 'BebasNeue',
                fontSize: 24,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Apple Wallet and Google Wallet passes will be available soon. '
              'For now, you can screenshot this ticket or use the share button.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 14,
                color: Colors.white.withAlpha(180),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildDialogButton(
                    'Copy Ticket ID',
                    Icons.copy,
                    () {
                      Clipboard.setData(ClipboardData(text: widget.ticketId));
                      Navigator.pop(ctx);
                      _showSuccessSnackBar('Ticket ID copied!', null);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDialogButton(
                    'Share Ticket',
                    null,
                    () {
                      Navigator.pop(ctx);
                      _shareTicket();
                    },
                    isPrimary: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// [icon] null: the app's share icon.
  Widget _buildDialogButton(String label, IconData? icon, VoidCallback onTap,
      {bool isPrimary = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isPrimary ? _accentYellow : Colors.white.withAlpha(15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon == null)
              AppShareIcon(
                  size: 18, color: isPrimary ? Colors.black : Colors.white)
            else
              Icon(icon,
                  size: 18, color: isPrimary ? Colors.black : Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isPrimary ? Colors.black : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccessSnackBar(String message, VoidCallback? onAction) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'DMSans')),
        backgroundColor: _cardDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: onAction != null
            ? SnackBarAction(
                label: 'Open', textColor: _accentYellow, onPressed: onAction)
            : null,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'DMSans')),
        backgroundColor: Colors.red.shade800,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Figma T3: the page on the primary teal, the ticket card, and Add to
    // wallet | Download in the foot (Download | Add to calendar where there
    // is no wallet). A club's own designed ticket, when the server has one,
    // takes the card's place (it is the same design as the PDF).
    return MoaThemeScope(
      child: Builder(builder: (context) {
        final c = context.moa;
        final TicketAction? primary;
        final TicketAction? secondary;
        if (_void) {
          primary = null;
          secondary = null;
        } else if (walletSupported) {
          primary = (
            label: _isAddingToWallet ? 'Adding…' : 'Add to wallet',
            icon: MoaIcons.wallet,
            onTap: _isAddingToWallet ? null : _addToWallet,
            key: TicketViewPage.walletKey,
          );
          secondary = _downloadAction();
        } else {
          primary = _downloadAction();
          secondary = (
            label: 'Calendar',
            icon: MoaIcons.calendar,
            onTap: _addToCalendar,
            key: TicketViewPage.calendarKey,
          );
        }
        return Scaffold(
          backgroundColor: c.linkText,
          body: Column(children: [
            SizedBox(height: MediaQuery.paddingOf(context).top),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: TicketScreenView(
                  onShare: _void ? null : _shareTicket,
                  shareKey: TicketViewPage.shareKey,
                  onMore: () => _showMore(context),
                  moreKey: TicketViewPage.moreKey,
                  primary: primary,
                  secondary: secondary,
                  above: [
                    if (!_void && _offline) _buildOfflineNotice(),
                    if (!_void && widget.onlineJoin != null && onlineJoinLine(widget.onlineJoin!) != null)
                      OnlineJoinCard(
                        join: widget.onlineJoin!,
                        buttonKey: TicketViewPage.joinKey,
                        onJoin: () {
                          final url = Uri.tryParse(widget.onlineJoin!.joinUrl ?? '');
                          if (url != null) unawaited(openExternally(url));
                        },
                      ),
                    if (!_void && widget.answersNeeded != null)
                      AnswersNeededNote(needed: widget.answersNeeded!),
                  ],
                  card: _revoked
                      ? _buildRevokedCard()
                      : widget.cancellation != null
                          ? _buildCancelledCard(widget.cancellation!)
                          : (_ticketImage != null || !_ticketImageFailed)
                              ? _buildTicketCard()
                              : _buildMoaCard(),
                  below: [
                    if (!_void && _ticketImage != null && widget.ticketType != null)
                      Center(child: _buildTicketTypeLine(widget.ticketType!)),
                    if (!_void) ..._extraActions(),
                    // The event's quest, when it runs one.
                    if (!_void && widget.eventId != null)
                      QuestCard(
                        eventId: widget.eventId!,
                        eventName: widget.eventName,
                        style: QuestCardStyle.dark,
                        onlyWhenTakingPart: true,
                      ),
                  ],
                ),
              ),
            ),
          ]),
        );
      }),
    );
  }

  TicketAction _downloadAction() => (
        label: _isDownloading ? 'Saving…' : 'Download',
        icon: MoaIcons.download,
        onTap: _isDownloading ? null : _downloadTicket,
        key: TicketViewPage.downloadKey,
      );

  /// Figma's ticket card, drawn here with the QR made from the code.
  Widget _buildMoaCard() {
    final start = widget.eventDateTime?.toLocal();
    final type = [
      widget.paid ? 'Paid' : 'Free',
      if ((widget.ticketType ?? '').trim().isNotEmpty) widget.ticketType!.trim(),
    ].join(' · ');
    return MoaTicketCard(
      poster: EventPosterImage(
        poster: widget.posterUrl,
        eventId: widget.eventId,
        startsAt: widget.eventDateTime,
        isOnline: widget.locationName == 'Online',
      ),
      title: widget.eventName,
      facts: [
        ('Date', start == null ? 'TBA' : DateFormat('EEE d MMM').format(start)),
        ('Time', start == null ? 'TBA' : DateFormat('h:mm a').format(start)),
        ('Venue', (widget.locationName ?? '').trim().isEmpty ? 'TBA' : widget.locationName!.trim()),
        ('Ticket ID', widget.ticketId),
        if ((widget.ticketHolderName ?? '').trim().isNotEmpty) ('Holder', widget.ticketHolderName!.trim()),
        ('Type', type),
      ],
      // Made on the phone from the plain ticket code, what the door scanner
      // reads: no network needed to show it.
      qr: Padding(
        padding: const EdgeInsets.all(12),
        child: QrImageView(
          key: TicketViewPage.qrKeyFor(widget.ticketId),
          data: widget.ticketId,
          version: QrVersions.auto,
          padding: EdgeInsets.zero,
          backgroundColor: Colors.white,
          eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF15181A)),
          dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square, color: Color(0xFF15181A)),
        ),
      ),
    );
  }

  /// The app bar's ⋮: Add to calendar, and Give my ticket back when the
  /// ticket can be (T6).
  Future<void> _showMore(BuildContext context) async {
    final c = context.moa;
    Widget row(String label, MoaIcons icon, VoidCallback? onTap, {Key? key, String? note}) => ListTile(
          key: key,
          enabled: onTap != null,
          leading: MoaIcon(icon, size: 20, color: onTap == null ? c.muted : c.ink),
          title: Text(label, style: MoaType.bodyStrong.copyWith(color: onTap == null ? c.muted : c.ink)),
          subtitle: note == null ? null : Text(note, style: MoaType.small.copyWith(color: c.muted)),
          onTap: onTap == null
              ? null
              : () {
                  Navigator.of(context).pop();
                  onTap();
                },
        );
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.bg,
      builder: (_) => MoaThemeScope(
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            row('Add to calendar', MoaIcons.calendar, _addToCalendar),
            if (!_void) row('Share ticket', MoaIcons.share, _shareTicket),
            if (!_void && widget.onTransfer != null)
              row('Transfer ticket', MoaIcons.send, widget.onTransfer!, key: TicketViewPage.transferKey),
            if (!_void && widget.onGiveBack != null)
              row('Cancel my ticket', MoaIcons.xCircle, widget.onGiveBack!, key: TicketViewPage.giveBackKey)
            else if (!_void && widget.giveBackBlocked != null)
              row('Cancel my ticket', MoaIcons.xCircle, null,
                  key: TicketViewPage.giveBackKey, note: widget.giveBackBlocked),
          ]),
        ),
      ),
    );
  }

  /// In place of the ticket: what happened, the event it was for, and no
  /// QR -- a revoked ticket must not look like one that gets you in.
  Widget _buildRevokedCard() {
    return Container(
      key: TicketViewPage.revokedKey,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.red.shade300.withAlpha(120), width: 1.5),
      ),
      child: Column(
        children: [
          Icon(Icons.block, size: 44, color: Colors.red.shade300),
          const SizedBox(height: 16),
          const Text(
            TicketViewPage.revokedMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${widget.eventName} · ${widget.ticketId}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 13,
              color: Colors.white.withAlpha(170),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'It will not be accepted at the door. If you think this is a '
            'mistake, contact the organiser.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 13,
              color: Colors.white.withAlpha(170),
            ),
          ),
        ],
      ),
    );
  }

  /// In place of the ticket for a cancelled event: the club's reason, that
  /// the ticket won't be needed, and the refund for a paid one.
  Widget _buildCancelledCard(EventCancellation cancelled) {
    return Column(
      children: [
        Text(
          '${widget.eventName} · ${widget.ticketId}',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'DMSans',
            fontSize: 13,
            color: Colors.white.withAlpha(170),
          ),
        ),
        const SizedBox(height: 12),
        CancelledNotice(
          cancellation: cancelled,
          registered: true,
          paid: widget.paid,
          dark: true,
        ),
      ],
    );
  }

  /// The ticket type, under the club's design.
  Widget _buildTicketTypeLine(String type) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        key: TicketViewPage.ticketTypeKey,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [_accentYellow, _accentGreen]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          'TICKET · ${type.toUpperCase()}',
          style: const TextStyle(
            fontFamily: 'DMSans',
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.black,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildOfflineNotice() {
    return Container(
      key: TicketViewPage.offlineNoticeKey,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _accentYellow.withAlpha(60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off, size: 16, color: _accentYellow),
          const SizedBox(width: 8),
          const Flexible(
            child: Text(
              TicketViewPage.offlineNotice,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketCard() {
    final image = _ticketImage;
    if (image != null) {
      final rendered = _buildRenderedTicket(image);
      if (!_refreshing) return rendered;
      // Asking the server again: a small spinner on the kept design.
      return Stack(
        children: [
          rendered,
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              key: TicketViewPage.refreshingKey,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(110),
                shape: BoxShape.circle,
              ),
              child: const SizedBox(
                width: 14,
                height: 14,
                child: AppSpinner(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (!_ticketImageFailed) {
      // Loading. A spinner the size of a ticket, not a flash of the drawn
      // card that then gets replaced.
      return AspectRatio(
        aspectRatio: 1560 / 690,
        child: Container(
          decoration: BoxDecoration(
            color: _cardDark,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _accentYellow.withAlpha(60), width: 1.5),
          ),
          child: const Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: AppSpinner(strokeWidth: 2.5, color: _accentYellow),
            ),
          ),
        ),
      );
    }
    return _buildMoaCard();
  }

  /// The club's design, rendered server-side, with the same glow treatment
  /// and, the first time it is shown, one pass of light across it.
  Widget _buildRenderedTicket(Uint8List bytes) {
    if (!_shone) {
      _shone = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !reduceMotion(context)) _shine.forward();
      });
    }
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _accentYellow
                    .withAlpha((20 + 15 * _pulseController.value).toInt()),
                blurRadius: 40 + (10 * _pulseController.value),
                spreadRadius: -10,
                offset: const Offset(0, 20),
              ),
            ],
          ),
          child: child,
        );
      },
      child: ClipRRect(
        key: TicketViewPage.renderedKey,
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Image.memory(
              bytes,
              fit: BoxFit.contain,
              width: double.infinity,
              // Decoded at the width it is drawn, not the render's own
              // (often print size); never larger than it came.
              cacheWidth: screenDecodeWidth(context),
              gaplessPlayback: true,
            ),
            Positioned.fill(
              child: IgnorePointer(child: _TicketShine(animation: _shine)),
            ),
          ],
        ),
      ),
    );
  }

  /// Under the card: the team and submission (competition) and the event's
  /// games, as ghost buttons.
  List<Widget> _extraActions() {
    return [
      // An event with a competition: the team and submission, as the
        // website's ticket links to.
        if (widget.eventId != null)
          Consumer(builder: (context, ref, _) {
            final enabled = ref
                    .watch(competitionEnabledProvider(widget.eventId!))
                    .valueOrNull ??
                false;
            if (!enabled) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: MoaButton(
                key: TicketViewPage.teamKey,
                icon: MoaIcons.users,
                label: 'Your team and submission',
                variant: MoaButtonVariant.ghost,
                expand: true,
                onPressed: () => GoRouter.maybeOf(context)?.push(
                    '/events/${widget.eventId}/compete',
                    extra: {'eventName': widget.eventName}),
              ),
            );
          }),

        // The event's games ("Play Hero Cards"), when it has any on: they
        // open on the website, signed in.
        if (widget.eventId != null && !_void)
          GamePlayButtons(
            eventId: widget.eventId!,
            padding: const EdgeInsets.only(top: 12),
            buttonBuilder: (context, offer, busy, onPressed) => MoaButton(
              key: GamePlayButtons.buttonKey(offer.kind),
              icon: MoaIcons.trophy,
              label: busy ? 'Opening...' : offer.label,
              variant: MoaButtonVariant.ghost,
              expand: true,
              onPressed: onPressed,
            ),
          ),
    ];
  }
}

/// Whether "Add to Wallet" is offered: Apple Wallet passes are iOS only.
bool get walletSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;




/// A soft band of light sweeping once across the ticket, corner to corner;
/// nothing at all before and after.
class _TicketShine extends AnimatedWidget {
  const _TicketShine({required Animation<double> animation})
      : super(listenable: animation);

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    if (t == 0 || t == 1) return const SizedBox.shrink();
    // The band's centre runs from before the left edge to past the right.
    final centre = Curves.easeInOut.transform(t) * 1.6 - 0.3;
    double at(double offset) => (centre + offset).clamp(0.0, 1.0);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withAlpha(0),
            Colors.white.withAlpha(56),
            Colors.white.withAlpha(0),
          ],
          stops: [at(-0.12), at(0), at(0.12)],
        ),
      ),
    );
  }
}
