import 'package:finnet/features/speakers/data/speakers_api.dart';
import 'package:finnet/features/speakers/domain/speaker.dart';
import 'package:finnet/shared/widgets/settings_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// "Speakers you follow" on Community (moved from Profile with the P1
/// redesign): opens the list. Hidden only once the server says it has no
/// speakers directory (404): there while the list loads, and when it fails
/// (the list says so and offers a retry).
class FollowedSpeakersEntry extends ConsumerWidget {
  const FollowedSpeakersEntry({super.key});

  static const rowKey = ValueKey('followed-speakers-entry');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed = ref.watch(followedSpeakersProvider);
    if (followed.hasValue && followed.value == null) return const SizedBox.shrink();
    return SettingsRow(
      key: rowKey,
      emoji: '🎤',
      label: 'Speakers you follow',
      onTap: () => context.push(followedSpeakersLocation),
    );
  }
}
