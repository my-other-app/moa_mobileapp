import 'package:finnet/features/home/presentation/redesign/following_feed_page.dart';
import 'package:finnet/features/threads/domain/entities/thread.dart';
import 'package:flutter_test/flutter_test.dart';

Thread _post(String id, {String body = 'Hello'}) => Thread(
      id: id,
      club: const ThreadClub(id: 1, name: 'IEDC CET'),
      body: body,
      createdAt: DateTime(2026, 12, 1),
    );

Map<String, dynamic> _event(int id) => {'id': id, 'name': 'E$id'};

List<String> _ids(List<FollowingItem> items) => [
      for (final i in items)
        switch (i) {
          FollowingEvent(:final event) => 'e${event['id']}',
          FollowingPost(:final post) => 'p${post.id}',
        },
    ];

void main() {
  test('posts and events take turns, a post first', () {
    final items = followingFeedItems(
      events: [_event(1), _event(2)],
      posts: [_post('a'), _post('b')],
      eventsComplete: true,
      postsComplete: true,
    );
    expect(_ids(items), ['pa', 'e1', 'pb', 'e2']);
  });

  test('a finished list lets the other run on', () {
    final items = followingFeedItems(
      events: [_event(1), _event(2), _event(3)],
      posts: [_post('a')],
      eventsComplete: true,
      postsComplete: true,
    );
    expect(_ids(items), ['pa', 'e1', 'e2', 'e3']);
  });

  test('a list with a page to come: the feed stops where it runs out', () {
    final items = followingFeedItems(
      events: [_event(1), _event(2), _event(3)],
      posts: [_post('a')],
      eventsComplete: true,
      postsComplete: false,
    );
    expect(_ids(items), ['pa']);
    expect(
      _ids(followingFeedItems(events: [], posts: [_post('a')], eventsComplete: false, postsComplete: true)),
      ['pa'],
    );
  });

  test('a post with a first line uses it as its title', () {
    expect(postHeadline(_post('a', body: 'Registrations are open\nOasis 6.0 — 120 spots.')),
        ('Registrations are open', 'Oasis 6.0 — 120 spots.'));
    expect(postHeadline(_post('a', body: 'Just one line')), ('New post', 'Just one line'));
  });

  test('followers with thousands separators', () {
    expect(formatFollowers(1240), '1,240');
    expect(formatFollowers(860), '860');
    expect(formatFollowers(1234567), '1,234,567');
  });
}
