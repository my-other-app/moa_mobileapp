import 'package:equatable/equatable.dart';
import 'package:finnet/features/discover/domain/discover_paging.dart';
import 'package:finnet/features/discover/domain/entities/discover_club.dart';
import 'package:finnet/features/discover/domain/entities/discover_event.dart';
import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/threads/domain/entities/thread.dart';

/// A category with how many upcoming events it has (the events list's
/// facets, the home page's categories).
class CategoryCount extends Equatable {
  const CategoryCount({required this.id, required this.name, this.upcoming});

  final int id;
  final String name;

  /// Null when not counted.
  final int? upcoming;

  @override
  List<Object?> get props => [id, name, upcoming];
}

/// A topic beside the events list, with what is on in it.
class TopicFacet extends Equatable {
  const TopicFacet({
    required this.id,
    required this.slug,
    required this.name,
    this.color,
    this.upcoming = 0,
  });

  final int id;
  final String slug;
  final String name;
  final String? color;
  final int upcoming;

  @override
  List<Object?> get props => [id, slug, name, color, upcoming];
}

/// An interest beside the clubs list, with how many clubs pick it.
class InterestCount extends Equatable {
  const InterestCount({required this.id, required this.name, this.clubs});

  final int id;
  final String name;
  final int? clubs;

  @override
  List<Object?> get props => [id, name, clubs];
}

/// How many events a search that found nothing would find with one filter
/// taken off (`relax[]` on `/discover/events`, batch 22 D3).
class RelaxCount extends Equatable {
  const RelaxCount({required this.total, this.capped = false});

  final int total;
  final bool capped;

  @override
  List<Object?> get props => [total, capped];
}

/// A page of `/discover/events`, with where the server placed the caller
/// and the facets beside the list.
class EventResults extends Equatable {
  const EventResults({
    this.page = const DiscoverPage<DiscoverEvent>(),
    this.where = DiscoverWhere.unknown,
    this.categories = const [],
    this.topics = const [],
    this.relax,
  });

  final DiscoverPage<DiscoverEvent> page;
  final DiscoverWhere where;
  final List<CategoryCount> categories;
  final List<TopicFacet> topics;

  /// On a first page that found nothing: the count with each filter that
  /// is on taken off, by the server's name for it (`q`, `when`,
  /// `category`, `topic` (topic and interest), `type`, `price`, `radius`).
  /// Null when not sent (an older server, or results were found).
  final Map<String, RelaxCount>? relax;

  /// The page as asked about [place]'s point: under its name. Without one,
  /// as the server placed the caller.
  EventResults about(DiscoverWhere? place) => place == null
      ? this
      : EventResults(
          page: page, where: place, categories: categories, topics: topics, relax: relax);

  @override
  List<Object?> get props => [page, where, categories, topics, relax];
}

/// A page of `/discover/clubs`.
class ClubResults extends Equatable {
  const ClubResults({
    this.page = const DiscoverPage<DiscoverClub>(),
    this.where = DiscoverWhere.unknown,
    this.interests = const [],
  });

  final DiscoverPage<DiscoverClub> page;
  final DiscoverWhere where;
  final List<InterestCount> interests;

  /// As [EventResults.about].
  ClubResults about(DiscoverWhere? place) => place == null
      ? this
      : ClubResults(page: page, where: place, interests: interests);

  @override
  List<Object?> get props => [page, where, interests];
}

/// The numbers on the front page.
class DiscoverStats extends Equatable {
  const DiscoverStats(
      {this.upcomingEvents = 0, this.clubs = 0, this.cities = 0});

  final int upcomingEvents;
  final int clubs;
  final int cities;

  @override
  List<Object?> get props => [upcomingEvents, clubs, cities];
}

/// `/discover/home`: what is on near the caller, this week, online and
/// popular; the clubs (nearest, or most followed); the clubs' latest posts.
///
/// [nearEvents], [nearClubs], [moreClubs] and [popularClubs] are what the
/// page shows: only what is within [nearKm] is called near, and only clubs
/// with a distance are put nearest first.
class DiscoverHome extends Equatable {
  const DiscoverHome({
    this.where = DiscoverWhere.unknown,
    this.near = const [],
    this.thisWeek = const [],
    this.online = const [],
    this.popular = const [],
    this.categories = const [],
    this.clubs = const [],
    this.clubsMore,
    this.threads = const [],
    this.stats = const DiscoverStats(),
  });

  final DiscoverWhere where;
  final List<DiscoverEvent> near;
  final List<DiscoverEvent> thisWeek;
  final List<DiscoverEvent> online;
  final List<DiscoverEvent> popular;
  final List<CategoryCount> categories;
  final List<DiscoverClub> clubs;

  /// `clubs_more`: the nearest clubs beyond [nearKm], each with its
  /// distance. Null from a server that does not send it, whose [clubs] are
  /// instead the nearest few however far.
  final List<DiscoverClub>? clubsMore;
  final List<Thread> threads;
  final DiscoverStats stats;

  /// Nothing at all to show.
  bool get isEmpty =>
      near.isEmpty &&
      thisWeek.isEmpty &&
      online.isEmpty &&
      popular.isEmpty &&
      clubs.isEmpty &&
      (clubsMore?.isEmpty ?? true) &&
      threads.isEmpty;

  /// The near rail: in-person events within [nearKm]. The server sends
  /// only those; anything else it might add is near no one, and is left
  /// out rather than shown as near.
  List<DiscoverEvent> get nearEvents => [
        if (where.isPlaced)
          for (final e in near)
            if (!e.isOnline && isNearby(e.distanceKm)) e,
      ];

  /// "Clubs near you": the clubs within [nearKm].
  List<DiscoverClub> get nearClubs => [
        if (where.isPlaced)
          for (final c in clubs)
            if (isNearby(c.distanceKm)) c,
      ];

  /// "More clubs": the clubs further than [nearKm], nearest first. From
  /// [clubsMore]; from a server without it, the far ones among [clubs],
  /// which were the nearest few however far (near Thiruvananthapuram: two
  /// within 11 km, then six from 126 to 415 km off).
  List<DiscoverClub> get moreClubs {
    if (!where.isPlaced) return const [];
    final seen = <Object>{};
    final far = [
      for (final c in [...clubs, ...?clubsMore])
        if (c.distanceKm != null &&
            !isNearby(c.distanceKm) &&
            seen.add(_clubKey(c)))
          c,
    ]..sort((a, b) => a.distanceKm!.compareTo(b.distanceKm!));
    return far;
  }

  /// "Popular clubs": the clubs sent without a distance -- the most
  /// followed, when there is no place or no club near it, or clubs with no
  /// place of their own -- less any already in another rail.
  List<DiscoverClub> get popularClubs {
    final shown = {
      for (final c in [...nearClubs, ...moreClubs]) _clubKey(c),
    };
    return [
      for (final c in clubs)
        if ((!where.isPlaced || c.distanceKm == null) &&
            !shown.contains(_clubKey(c)))
          c,
    ];
  }

  static Object _clubKey(DiscoverClub c) => c.slug ?? c.id;

  /// The page as asked about [place]'s point: under its name. Without one,
  /// as the server placed the caller.
  DiscoverHome about(DiscoverWhere? place) => place == null
      ? this
      : DiscoverHome(
          where: place,
          near: near,
          thisWeek: thisWeek,
          online: online,
          popular: popular,
          categories: categories,
          clubs: clubs,
          clubsMore: clubsMore,
          threads: threads,
          stats: stats,
        );

  @override
  List<Object?> get props => [
        where,
        near,
        thisWeek,
        online,
        popular,
        categories,
        clubs,
        clubsMore,
        threads,
        stats
      ];
}

/// How many events each day of a month has (`/discover/calendar`): days in
/// India, only days with something on.
class CalendarMonth extends Equatable {
  const CalendarMonth({required this.month, this.days = const {}});

  /// `YYYY-MM`.
  final String month;

  /// `YYYY-MM-DD` to a count above zero.
  final Map<String, int> days;

  int countOn(String day) => days[day] ?? 0;

  /// The month's days with something on, in order.
  List<String> get busyDays => (days.keys.toList()..sort());

  /// Events touching the month's days (one over three days counts thrice).
  int get total => days.values.fold(0, (sum, n) => sum + n);

  @override
  List<Object?> get props => [month, days];
}
