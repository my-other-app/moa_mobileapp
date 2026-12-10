import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:finnet/app/router/web_links.dart';
import 'package:finnet/core/config/app_config.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/speakers/presentation/redesign/speaker_message_sheet.dart';
import 'package:finnet/features/speakers/presentation/redesign/speaker_profile_view.dart';
import 'package:share_plus/share_plus.dart';
import 'package:finnet/common/models/events/event_page_model.dart';
import 'package:finnet/core/themes/app_colors.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/speakers/data/speakers_api.dart';
import 'package:finnet/features/speakers/domain/speaker.dart';
import 'package:finnet/shared/utils/external_links.dart';
import 'package:finnet/shared/utils/share_origin.dart';
import 'package:finnet/shared/widgets/app_network_image.dart';
import 'package:finnet/shared/widgets/detail_sheet.dart' show personLinkIcon;
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:finnet/shared/widgets/toast.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';

/// A speaker's page, by slug: the profile, or -- for a merged one -- the
/// profile it was merged into (one hop). Read again when the person signs
/// in or out: "following" is theirs.
final speakerPageProvider = FutureProvider.autoDispose
    .family<SpeakerLookup, String>((ref, slug) async {
  ref.watch(isAuthenticatedProvider);
  final api = ref.watch(speakersApiProvider);
  final first = await api.profile(slug);
  if (first is SpeakerMoved) {
    final next = await api.profile(first.slug);
    return next is SpeakerMoved ? const SpeakerMissing() : next;
  }
  return first;
});

/// `/speakers/{slug}` (the website's address too): a speaker's photo,
/// headline, bio and links, their upcoming and past talks -- each opening
/// its event -- and Follow, for a signed-in person (feature-register
/// `speakers-contract.md`). Open without an account; following asks for
/// one.
class SpeakerPage extends ConsumerStatefulWidget {
  const SpeakerPage({super.key, required this.slug});

  final String slug;

  static const followKey = ValueKey('speaker-follow');
  static const missingKey = ValueKey('speaker-missing');
  static const upcomingKey = ValueKey('speaker-upcoming');
  static const pastKey = ValueKey('speaker-past');

  @override
  ConsumerState<SpeakerPage> createState() => _SpeakerPageState();
}

class _SpeakerPageState extends ConsumerState<SpeakerPage> {
  /// The person's own choice since the page was read, over the page's.
  bool? _following;
  int? _followers;
  bool _busy = false;

  Future<void> _toggle(SpeakerProfile profile) async {
    final here = speakerRoute(widget.slug);
    if (!ensureSignedIn(context, ref, 'Sign in to follow speakers and hear '
        'when they are speaking next.', returnTo: here)) {
      return;
    }
    if (_busy) return;
    final was = _following ?? profile.following;
    final count = _followers ?? profile.followersCount;
    setState(() {
      _busy = true;
      _following = !was;
      _followers = was ? (count > 0 ? count - 1 : 0) : count + 1;
    });
    try {
      final api = ref.read(speakersApiProvider);
      final answer = was
          ? await api.unfollow(profile.slug)
          : await api.follow(profile.slug);
      if (!mounted) return;
      // Profile > Speakers I Follow, should it be open beneath this page.
      ref.invalidate(followedSpeakersProvider);
      // The server's count, when it gives one: others follow too.
      setState(() {
        _busy = false;
        if (answer != null) {
          _following = answer.following;
          _followers = answer.followersCount ?? _followers;
        }
      });
      if (!was) {
        showToast(context,
            "You're following ${profile.name}. We'll tell you when they speak.");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _following = was;
        _followers = count;
      });
      showToast(
        context,
        extractErrorMessage(e,
            defaultMessage: was
                ? "Couldn't unfollow. Try again."
                : "Couldn't follow. Try again."),
        icon: Icons.error_outline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lookup = ref.watch(speakerPageProvider(widget.slug));
    final found = switch (lookup.valueOrNull) {
      SpeakerFound(:final profile) => profile,
      _ => null,
    };
    return MoaThemeScope(
      child: Builder(builder: (context) {
        final c = context.moa;
        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              MoaAppBar(
                title: 'Speaker',
                inline: true,
                actions: [
                  if (found != null)
                    MoaAppBarIcon(
                        key: const ValueKey('speaker-share'),
                        icon: MoaIcons.share,
                        label: 'Share speaker',
                        onTap: () => _share(context, found)),
                ],
              ),
              Expanded(
                child: lookup.when(
                  loading: () => Center(child: AppSpinner(strokeWidth: 2, color: c.ink)),
                  error: (e, _) => ErrorView(
                    message: extractErrorMessage(e, defaultMessage: "Couldn't load this speaker."),
                    onRetry: () => ref.invalidate(speakerPageProvider(widget.slug)),
                  ),
                  data: (found) => switch (found) {
                    SpeakerFound(:final profile) => _profile(context, profile),
                    _ => _Missing(slug: widget.slug),
                  },
                ),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Future<void> _message(SpeakerProfile profile) async {
    if (!ensureSignedIn(context, ref, 'Sign in to message ${profile.name}.',
        returnTo: speakerRoute(widget.slug))) {
      return;
    }
    // Their next talk's club, else the server picks the latest talk's.
    final next = profile.upcoming.isEmpty ? null : profile.upcoming.first.eventId;
    final sent = await showSpeakerMessageSheet(context,
        speakerName: profile.name,
        send: (text) => ref.read(speakersApiProvider).message(profile.slug, text, eventId: next));
    if (sent && mounted) showToast(context, 'Sent. The club will reply by email.');
  }

  Future<void> _share(BuildContext context, SpeakerProfile profile) async {
    final link = '${AppConfig.publicSiteUrl}/speakers/${profile.slug}';
    // iPad and iOS 26 need somewhere to point the sheet.
    final box = context.findRenderObject() as RenderBox?;
    await Share.share('${profile.name}\n$link',
        sharePositionOrigin: anchoredShareOrigin(
            box == null || !box.hasSize ? null : box.localToGlobal(Offset.zero) & box.size));
  }

  /// E14 (Figma 540:23256): photo, name, role · city, Follow, stats, About
  /// with topics and links, Speaking at (upcoming events), Past talks.
  /// "Message" (when `can_message`) writes to the hosting club's inbox;
  /// "Rating" shows from 3 ratings (backend batch 8, waits on deploy).
  Widget _profile(BuildContext context, SpeakerProfile profile) {
    final c = context.moa;
    final following = _following ?? profile.following;
    final followers = _followers ?? profile.followersCount;
    final photo = profile.photo;
    final talks = profile.upcoming.length + profile.past.length;
    Widget poster(SpeakerTalk talk) => AppNetworkImage(
          url: talk.poster,
          width: 88,
          height: 88,
          errorWidget: (_) => ColoredBox(color: c.sunken, child: const SizedBox.expand()),
        );
    return AppRefresh(
      color: c.ink,
      onRefresh: () async {
        setState(() {
          _following = null;
          _followers = null;
        });
        final fresh = ref.refresh(speakerPageProvider(widget.slug).future);
        await fresh;
      },
      child: SpeakerProfileView(
        name: profile.name,
        initials: profile.initials,
        photo: photo == null
            ? null
            : appImageProvider(photo, decodeWidth: decodeWidthFor(96, 96, MediaQuery.devicePixelRatioOf(context))),
        subtitle: [
          if (profile.headline != null) profile.headline!,
          if (profile.city != null) profile.city!,
        ].join(' · ').ifEmptyNull,
        following: following,
        onFollow: () => _toggle(profile),
        followKey: SpeakerPage.followKey,
        secondLabel: profile.canMessage ? 'Message' : null,
        onSecond: profile.canMessage ? () => _message(profile) : null,
        stats: [
          ('🎤', 'Talks', '$talks'),
          ('👥', 'Followers', compactCount(followers)),
          if (profile.rating case final rating?) ('⭐', 'Rating', rating.average.toStringAsFixed(1)),
        ],
        bio: profile.bio,
        topics: profile.topics,
        extra: [
          if (profile.links.isNotEmpty)
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final link in profile.links) _LinkButton(link: link),
            ]),
        ],
        upcoming: [
          for (final talk in profile.upcoming)
            SpeakerEventLine(
              key: ValueKey('speaker-talk-${talk.eventId}'),
              thumb: poster(talk),
              club: talk.clubName,
              title: talk.eventName,
              date: talk.date == null
                  ? null
                  : DateFormat('EEE d MMM · h:mm a').format(talk.date!.toLocal()),
              place: talk.talkTitle == null ? null : '“${talk.talkTitle}”',
              onTap: () => context.push(talk.eventRoute),
            ),
        ],
        upcomingKey: SpeakerPage.upcomingKey,
        past: [
          for (final talk in profile.past)
            SpeakerTalkLine(
              key: ValueKey('speaker-talk-${talk.eventId}'),
              title: talk.talkTitle ?? talk.eventName,
              subtitle: [
                if (talk.talkTitle != null) talk.eventName else if (talk.clubName != null) talk.clubName!,
                if (talk.date != null) DateFormat('MMM yyyy').format(talk.date!.toLocal()),
              ].join(' · ').ifEmptyNull,
              onTap: () => context.push(talk.eventRoute),
            ),
        ],
        pastKey: SpeakerPage.pastKey,
        empty: 'No talks listed yet. Follow to hear when there is one.',
      ),
    );
  }
}

extension on String {
  String? get ifEmptyNull => isEmpty ? null : this;
}

/// 41, 999, 2.3k, 12k: the stat tile's count.
String compactCount(int n) {
  if (n < 1000) return '$n';
  final k = n / 1000;
  return k < 10 ? '${(k * 10).floor() / 10}k'.replaceAll('.0k', 'k') : '${k.floor()}k';
}

class _LinkButton extends ConsumerWidget {
  const _LinkButton({required this.link});

  final PersonLink link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton.icon(
      key: ValueKey('speaker-link-${link.kind.name}'),
      onPressed: () async {
        final opened = await ref.read(linkLauncherProvider)(link.uri);
        if (!opened && context.mounted) {
          showToast(context, "Couldn't open that link",
              icon: Icons.error_outline);
        }
      },
      icon: Icon(personLinkIcon(link.kind), size: 18),
      label: Text(link.label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: const TextStyle(fontSize: 14),
      ),
    );
  }
}

class _Missing extends ConsumerWidget {
  const _Missing({required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      key: SpeakerPage.missingKey,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎤', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 12),
            const Text("This speaker's page isn't available",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              'Their talks are still on the events’ pages.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              key: const ValueKey('speaker-open-website'),
              onPressed: () => ref.read(linkLauncherProvider)(
                  websiteUriFor(speakerRoute(slug))),
              child: const Text('OPEN ON THE WEBSITE'),
            ),
          ],
        ),
      ),
    );
  }
}
