import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/discover/presentation/redesign/discover_event_row.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:intl/intl.dart';
import 'package:finnet/features/discover/domain/discover_days.dart';
import 'package:finnet/features/discover/domain/entities/discover_results.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_sections.dart';
import 'package:finnet/shared/widgets/error_view.dart';

const _weekdayNames = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
  'Sunday', //
];

/// The day a month opens on: today in this month; otherwise its first day
/// with something on; otherwise none.
String? defaultDayFor(String month, CalendarMonth? counts, {String? today}) {
  final now = today ?? istDay();
  if (monthOf(now) == month) return now;
  return counts?.busyDays.firstOrNull;
}

/// Find events as a calendar: the month with a dot on each day that has
/// something on (from `/discover/calendar`, with the list's filters), and
/// the chosen day's events under it.
class DiscoverCalendarView extends ConsumerWidget {
  const DiscoverCalendarView({
    super.key,
    required this.filters,
    required this.month,
    required this.selectedDay,
    required this.onMonth,
    required this.onDay,
    this.today,
  });

  final EventFilters filters;
  final String month;

  /// Null: [defaultDayFor].
  final String? selectedDay;
  final ValueChanged<String> onMonth;
  final ValueChanged<String> onDay;

  /// For tests; India's today otherwise.
  final String? today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (filters: filters.normalized(), month: month);
    final counts = ref.watch(calendarMonthProvider(key));
    final now = today ?? istDay();
    final data = counts.valueOrNull;
    final day = selectedDay != null && monthOf(selectedDay!) == month
        ? selectedDay
        : defaultDayFor(month, data, today: now);

    Widget grid;
    if (data == null && counts.isLoading) {
      grid = const SizedBox(key: ValueKey('calendar-loading'), height: 232, child: Center(child: AppSpinner()));
    } else if (data == null) {
      grid = ErrorView(
        compact: true,
        message: "We couldn't load this month right now.",
        onRetry: () => ref.invalidate(calendarMonthProvider(key)),
      );
    } else {
      grid = CalendarMonthGrid(
        month: month,
        busy: (d) => data.countOn(d) > 0,
        today: now,
        selected: day,
        onDay: onDay,
      );
    }

    final empty = data != null && data.days.isEmpty;
    return CustomScrollView(
      key: const ValueKey('discover-calendar'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
          sliver: SliverList.list(children: [
            CalendarMonthHead(
              label: monthLabel(month),
              onPrevious: () => onMonth(addMonths(month, -1)),
              onNext: () => onMonth(addMonths(month, 1)),
            ),
            const SizedBox(height: MoaSpace.s16),
            grid,
            const SizedBox(height: MoaSpace.s16),
            const CalendarLegend(),
            const SizedBox(height: MoaSpace.s16),
          ]),
        ),
        if (empty)
          SliverToBoxAdapter(
            child: DiscoverEmpty(
              title: 'Nothing on in ${monthWord(month)}',
              message: 'Try the next month, or fewer filters.',
              actionLabel: '${monthWord(addMonths(month, 1))} →',
              onAction: () => onMonth(addMonths(month, 1)),
            ),
          )
        else if (day != null)
          _DayEvents(filters: filters, day: day, count: data?.countOn(day)),
      ],
    );
  }
}

/// X6's month line: "DECEMBER 2026" and the two arrows (40 px each).
class CalendarMonthHead extends StatelessWidget {
  const CalendarMonthHead({super.key, required this.label, required this.onPrevious, required this.onNext});

  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    Widget arrow(Key key, MoaIcons icon, String tip, VoidCallback? onTap) => Semantics(
          button: true,
          label: tip,
          excludeSemantics: true,
          child: GestureDetector(
            key: key,
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Center(child: MoaIcon(icon, size: 24, color: c.ink)),
            ),
          ),
        );
    return SizedBox(
      height: 40,
      child: Row(children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            header: true,
            child: Text(label.toUpperCase(), maxLines: 1, style: MoaType.sectionTitle.copyWith(color: c.ink)),
          ),
        ),
        arrow(const ValueKey('calendar-previous'), MoaIcons.chevronLeft, 'Previous month', onPrevious),
        const SizedBox(width: MoaSpace.s8),
        arrow(const ValueKey('calendar-next'), MoaIcons.chevronRight, 'Next month', onNext),
      ]),
    );
  }
}

/// X6's month: M–S initials, then weeks of 44x48 days (6 apart) spread
/// across the width; the days around the month grey; today outlined, the
/// chosen day lime, a dot under a day with events.
class CalendarMonthGrid extends StatelessWidget {
  const CalendarMonthGrid({
    super.key,
    required this.month,
    required this.busy,
    required this.today,
    required this.selected,
    required this.onDay,
  });

  final String month;
  final bool Function(String day) busy;
  final String today;
  final String? selected;
  final ValueChanged<String> onDay;

  static const _initials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final weeks = monthWeeks(month);
    // The days before and after the month, to fill its first and last weeks.
    final first = weeks.first.whereType<String>().first;
    final lead = weeks.first.where((d) => d == null).length;
    final last = weeks.last.whereType<String>().last;
    final initial = MoaType.caption.copyWith(
      fontSize: 11,
      height: 1,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation('wght', 700)],
      letterSpacing: 0.88,
      color: c.muted,
    ).opsz;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 16,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < 7; i++)
            SizedBox(
              width: 44,
              child: Semantics(
                label: _weekdayNames[i],
                excludeSemantics: true,
                child: Text(_initials[i], textAlign: TextAlign.center, style: initial),
              ),
            ),
        ]),
      ),
      for (final week in weeks) ...[
        const SizedBox(height: MoaSpace.s6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var i = 0; i < 7; i++)
            if (week[i] case final day?)
              _DayCell(
                day: day,
                busy: busy(day),
                isToday: day == today,
                isSelected: day == selected,
                onTap: () => onDay(day),
              )
            else
              _OutsideDay(
                day: identical(week, weeks.first)
                    ? addDays(first, i - lead)
                    : addDays(last, i - week.whereType<String>().length + 1),
              ),
        ]),
      ],
    ]);
  }
}

class _OutsideDay extends StatelessWidget {
  const _OutsideDay({required this.day});

  final String day;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return ExcludeSemantics(
      child: SizedBox(
        width: 44,
        height: 48,
        child: Padding(
          padding: const EdgeInsets.only(top: 11),
          child: Text('${int.parse(day.substring(8, 10))}',
              textAlign: TextAlign.center, style: MoaType.labelStrong.copyWith(color: c.text)),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.busy,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final String day;
  final bool busy;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final number = int.parse(day.substring(8, 10));
    final fg = isSelected ? c.onAccent : c.ink;
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${dayShort(day)}${isToday ? ', today' : ''}: ${busy ? 'has events' : 'nothing on'}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: ValueKey('calendar-day-$day'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 48,
          decoration: BoxDecoration(
            color: isSelected ? c.accent : null,
            border: isToday && !isSelected ? Border.all(color: c.ink) : null,
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('$number', style: MoaType.labelStrong.copyWith(color: fg)),
            const SizedBox(height: MoaSpace.s2),
            SizedBox(
              width: 5,
              height: 5,
              child: busy
                  ? DecoratedBox(
                      key: ValueKey('calendar-dot-$day'),
                      decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
                    )
                  : null,
            ),
          ]),
        ),
      ),
    );
  }
}

/// "• Has events  ▢ Today".
class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final style = MoaType.postByline.copyWith(color: c.muted);
    return SizedBox(
      height: 20,
      child: Row(children: [
        Container(width: 5, height: 5, decoration: BoxDecoration(color: c.ink, shape: BoxShape.circle)),
        const SizedBox(width: MoaSpace.s6),
        Text('Has events', style: style),
        const SizedBox(width: MoaSpace.s16),
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(border: Border.all(color: c.ink), borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: MoaSpace.s6),
        Text('Today', style: style),
      ]),
    );
  }
}

/// "SATURDAY, 12 DEC" and "3 events" over the day's rows.
class CalendarDayHead extends StatelessWidget {
  const CalendarDayHead({super.key, required this.day, this.count});

  final String day;
  final String? count;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final at = DateTime.utc(int.parse(day.substring(0, 4)), int.parse(day.substring(5, 7)), int.parse(day.substring(8)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(DateFormat('EEEE, d MMM').format(at).toUpperCase(),
          key: const ValueKey('calendar-day-heading'), style: MoaType.cardTitle.copyWith(color: c.ink, height: 27 / 26)),
      if (count != null) ...[
        const SizedBox(height: MoaSpace.s2),
        Text(count!, style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
      ],
    ]);
  }
}

/// The chosen day's events: the list's search, for that day.
class _DayEvents extends ConsumerWidget {
  const _DayEvents({required this.filters, required this.day, this.count});

  final EventFilters filters;
  final String day;
  final int? count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dayFilters = filters.forDay(day);
    final state = ref.watch(eventSearchProvider(dayFilters));
    final notifier = ref.read(eventSearchProvider(dayFilters).notifier);
    final c = context.moa;
    final n = state.items.isNotEmpty ? state.total : count;
    final header = CalendarDayHead(day: day, count: n != null && n > 0 ? plural(n, 'event') : null);

    List<Widget> body;
    if (state.isLoading && state.items.isEmpty) {
      body = const [Padding(padding: EdgeInsets.all(24), child: Center(child: AppSpinner()))];
    } else if (state.error != null && state.items.isEmpty) {
      body = [ErrorView(compact: true, message: state.error, onRetry: notifier.load)];
    } else if (state.items.isEmpty) {
      body = [
        Text('Nothing on this day. Pick another one with a dot.',
            style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
      ];
    } else {
      askSavedMarks(ref, state.items);
      body = [
        ...moaRowsWithDividers(context, [
          for (final e in state.items) DiscoverEventRow(key: ValueKey('discover-event-${e.id}'), event: e),
        ]),
        PagedFooter(state: state, onLoadMore: notifier.loadMore),
      ];
    }
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(MoaSpace.s16, 0, MoaSpace.s16, MoaSpace.s16 + MediaQuery.paddingOf(context).bottom),
      sliver: SliverList.list(children: [header, const SizedBox(height: MoaSpace.s16), ...body]),
    );
  }
}
