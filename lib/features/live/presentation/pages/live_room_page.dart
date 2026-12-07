import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/events/presentation/utils/event_errors.dart'
    show readableError;
import 'package:finnet/features/live/data/live_room_api.dart';
import 'package:finnet/features/live/domain/live_theme.dart'
    show LiveThemeState;
import 'package:finnet/features/live/live_routes.dart';
import 'package:finnet/features/live/presentation/cubits/live_room_cubit.dart';
import 'package:finnet/features/live/presentation/widgets/live_widgets.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';
import 'package:finnet/shared/widgets/selected_value_builder.dart';

/// The event's live room, in the app: the organiser's updates, the poll
/// that is up, questions from the floor, and the way into the quiz.
///
/// Open without an account, as on the website. Kept current while it is on
/// screen: the room's stream when the server has one, else a read every
/// five seconds; nothing while the app is in the background.
class LiveRoomPage extends ConsumerStatefulWidget {
  const LiveRoomPage({super.key, required this.eventRef, this.eventName});

  /// The event's id or slug, as the address has it.
  final String eventRef;

  /// The event's name, shown while the room loads.
  final String? eventName;

  @override
  ConsumerState<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends ConsumerState<LiveRoomPage>
    with WidgetsBindingObserver {
  LiveRoomCubit? _cubit;

  /// The room as the cubit last said. Not page state: each part of the
  /// page listens to its own slice ([SelectedValueBuilder]), so a vote
  /// anyone casts redraws the questions, not the whole room.
  final _live = ValueNotifier<LiveRoomState>(const LiveRoomState());
  LiveRoomState get _state => _live.value;
  String? _resolveError;
  bool _unknownEvent = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resolve();
  }

  Future<void> _resolve() async {
    setState(() {
      _resolveError = null;
      _unknownEvent = false;
    });
    final api = ref.read(liveRoomApiProvider);
    int? id;
    try {
      id = await api.resolveEventId(widget.eventRef);
    } catch (e) {
      if (!mounted) return;
      setState(() => _resolveError = readableError(e,
          fallback: 'The live room could not load. Please try again.'));
      return;
    }
    if (!mounted) return;
    if (id == null || id <= 0) {
      setState(() => _unknownEvent = true);
      return;
    }
    final cubit = LiveRoomCubit(api: api, eventId: id)
      ..onStateChanged = (s) {
        if (mounted) _live.value = s;
      };
    _live.value = cubit.state;
    setState(() => _cubit = cubit);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.hidden) {
      cubit.hidden();
    }
    cubit.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _cubit?.shown();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _cubit?.hidden();
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cubit?.dispose();
    _live.dispose();
    super.dispose();
  }

  String? get _signedInName {
    if (!ref.watch(isAuthenticatedProvider)) return null;
    final name = ref.watch(profileProvider).profile?.fullName.trim() ?? '';
    return name.isEmpty ? null : name;
  }

  Future<void> _openQuiz() async {
    final cubit = _cubit;
    if (cubit == null) return;
    // Away from the room while in the quiz: it stops reading, and reads
    // again on the way back.
    cubit.hidden();
    await openLiveRoom(context, cubit.eventId,
        eventName: _state.room?.eventName ?? widget.eventName,
        quiz: true,
        theme: _state.room?.theme);
    if (mounted) cubit.shown();
  }

  @override
  Widget build(BuildContext context) {
    final signedInName = _signedInName;
    // The frame redraws only when the event's name or look changes.
    return SelectedValueBuilder<LiveRoomState, (String?, LiveThemeState?)>(
      listenable: _live,
      select: (s) => (s.room?.eventName ?? widget.eventName, s.room?.theme),
      builder: (context, frame) {
        final (name, theme) = frame;
        // The organiser's look once the room says it; the room's own until
        // then, and for an event that never saved one.
        final look = LiveLook.from(theme);
        return LiveThemed(
          look: look,
          child: Scaffold(
            backgroundColor: look.page,
            extendBodyBehindAppBar: look.barOverBackdrop,
            appBar:
                liveAppBar(context, look, title: 'Live room', subtitle: name),
            body: LiveBackdrop(
                child: SafeArea(child: _body(context, signedInName))),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, String? signedInName) {
    if (_unknownEvent) {
      return const _Message(
        title: 'This live room isn’t available',
        text: 'The event could not be found.',
      );
    }
    if (_resolveError != null) {
      return _Message(
        title: 'The room could not load',
        text: _resolveError!,
        action: 'Try again',
        onAction: _resolve,
      );
    }
    final cubit = _cubit;
    if (cubit == null) return const _Opening();
    // Which parts show, and in what state: redrawn only when one comes or
    // goes; each part then follows its own slice.
    return SelectedValueBuilder<LiveRoomState, _Layout>(
      listenable: _live,
      select: _layoutOf,
      builder: (context, layout) {
        final room = _state.room;
        if (room == null && layout.loading) return const _Opening();
        if (room == null) {
          if (layout.notFound) {
            return const _Message(
              title: 'This live room isn’t available',
              text: 'The organiser hasn’t opened a live room for this event.',
            );
          }
          return _Message(
            title: 'The room could not load',
            text: layout.loadError ??
                'Please check your connection and try again.',
            action: 'Try again',
            onAction: cubit.refresh,
          );
        }
        return _room(cubit, layout, signedInName);
      },
    );
  }

  /// A part of the room that redraws only when its [select]ed slice does,
  /// painted on its own layer.
  Widget _part<T>(T Function(LiveRoomState s) select,
      Widget Function(BuildContext context, T part) builder) {
    return RepaintBoundary(
      child: SelectedValueBuilder<LiveRoomState, T>(
        listenable: _live,
        select: select,
        builder: builder,
      ),
    );
  }

  Widget _room(LiveRoomCubit cubit, _Layout layout, String? signedInName) {
    // Loudest first: whatever needs an answer now, then what the host
    // last said, then the floor, then the feed.
    final children = <Widget>[
      const LiveLogo(),
      _part(
        (s) => (
          s.room!.isClosed,
          s.room!.poll != null,
          s.room!.qaOpen,
          s.room!.quizLive,
          s.room!.isEventLive,
        ),
        (_, __) => LiveStatusBar(room: _state.room!),
      ),
      if (layout.connectionLost) LiveConnectionBar(onRetry: cubit.refresh),
      if (layout.closed) const _ClosedLine(),
      if (layout.pollId != null)
        _part(
          (s) => (s.room!.poll, s.answering, s.pollError),
          (_, part) {
            final (poll, answering, error) = part;
            return PollCard(
              key: ValueKey('poll-${layout.pollId}'),
              poll: poll!,
              busy: answering,
              error: error,
              closed: layout.closed,
              onAnswer: cubit.respondWith,
            );
          },
        ),
      if (layout.quizLive && !layout.closed)
        _part(
          (s) => s.room!.quizTitle,
          (_, title) => QuizEntryCard(title: title, onJoin: _openQuiz),
        ),
      if (layout.hasBanner)
        _part((s) => s.room!.banner,
            (_, banner) => LiveBannerCard(update: banner!)),
      _part(
        (s) => (
          s.room!.questions,
          s.canAsk,
          s.room!.approveFirst,
          s.qaRefused,
          s.asking,
          s.askNote,
          s.askError,
          s.voting,
        ),
        (_, q) => QuestionsSection(
          questions: q.$1,
          canAsk: q.$2,
          approveFirst: q.$3,
          refused: q.$4,
          asking: q.$5,
          note: q.$6,
          error: q.$7,
          voting: q.$8,
          defaultName: signedInName,
          onAsk: (text, name) => cubit.ask(text, name: name),
          onVote: cubit.toggleVote,
        ),
      ),
      if (layout.hasEarlier)
        _part((s) => s.room!.updates,
            (_, __) => EarlierUpdates(updates: _state.room!.earlier)),
      if (layout.empty) _EmptyRoom(closed: layout.closed),
    ];
    return AppRefresh(
      onRefresh: cubit.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        physics: const AlwaysScrollableScrollPhysics(),
        children: children,
      ),
    );
  }
}

/// Which parts of the room show: the page's outline, compared field by
/// field, so it is rebuilt only when a part comes or goes.
typedef _Layout = ({
  bool loading,
  bool notFound,
  String? loadError,
  bool hasRoom,
  bool connectionLost,
  bool closed,
  Object? pollId,
  bool quizLive,
  bool hasBanner,
  bool hasEarlier,
  bool empty,
});

_Layout _layoutOf(LiveRoomState s) {
  final room = s.room;
  return (
    loading: s.loading,
    notFound: s.notFound,
    loadError: s.loadError,
    hasRoom: room != null,
    connectionLost: s.connectionLost,
    closed: room?.isClosed ?? false,
    pollId: room?.poll?.id,
    quizLive: room?.quizLive ?? false,
    hasBanner: room?.banner != null,
    hasEarlier: room?.earlier.isNotEmpty ?? false,
    empty: room?.isEmpty ?? false,
  );
}

class _Opening extends StatelessWidget {
  const _Opening();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: LiveWaiting(
        icon: Icons.podcasts_rounded,
        title: 'Opening the room…',
        text: 'Picking up what the host has going on.',
        spinner: true,
        onPage: true,
      ),
    );
  }
}

/// The event is over: why the room no longer moves.
class _ClosedLine extends StatelessWidget {
  const _ClosedLine();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        'The event is over and the live room has closed. What was said '
        'stays here to read.',
        style: TextStyle(
            fontSize: 13,
            height: 1.4,
            color: LiveLook.of(context).mutedOnPage),
      ),
    );
  }
}

class _EmptyRoom extends StatelessWidget {
  const _EmptyRoom({required this.closed});
  final bool closed;

  @override
  Widget build(BuildContext context) {
    return LiveWaiting(
      icon: closed ? Icons.inbox_outlined : Icons.hourglass_empty_rounded,
      title: closed
          ? 'Nothing happened in this room'
          : 'Nothing in the room yet',
      text: closed
          ? 'The organiser didn’t use the live room for this event.'
          : 'Waiting for the host to start something. Updates, polls, the '
              'quiz and questions from the floor show here as they do.',
      spinner: !closed,
      onPage: true,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.text,
    this.action,
    this.onAction,
  });

  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final look = LiveLook.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: look.custom ? look.onPage : null)),
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: look.mutedOnPage)),
            if (action != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onAction,
                style: liveButtonStyle(look,
                    minimumSize: const Size(160, liveTapTarget)),
                child: Text(action!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
