import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../../services/ha_calendar.dart';
import '../../services/ha_client.dart';
import '../../state/calendar.dart';
import '../../state/display_state.dart';
import '../../state/ha_info.dart';
import '../../state/settings.dart';
import '../../utils/ha_icons.dart';
import 'boards_screen.dart';
import 'weather_board.dart';

/// How far ahead the calendar goes, in weeks.
const _maxWeeksAhead = 8;

/// One colour per chosen calendar, in the order of the settings.
const _calendarColors = [
  Color(0xFF4FC3F7),
  Color(0xFFFFB74D),
  Color(0xFF81C784),
  Color(0xFFE57373),
  Color(0xFFBA68C8),
  Color(0xFFFFF176),
];

/// A week, Monday to Sunday: each day with its weather and events. Swipe
/// or the arrows for the next weeks.
class CalendarBoard extends ConsumerStatefulWidget {
  const CalendarBoard({super.key});

  @override
  ConsumerState<CalendarBoard> createState() => _CalendarBoardState();
}

class _CalendarBoardState extends ConsumerState<CalendarBoard> {
  /// 0 is this week.
  int _weeksAhead = 0;

  void _go(int weeksAhead) =>
      setState(() => _weeksAhead = weeksAhead.clamp(0, _maxWeeksAhead));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final thisMonday = weekStart(now);
    final monday = DateTime(
      thisMonday.year,
      thisMonday.month,
      thisMonday.day + 7 * _weeksAhead,
    );
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);
    final isPrivate = ref.watch(
      displayProvider.select((display) => display.isPrivate),
    );
    final calendarIds = ref.watch(
      settingsProvider.select((settings) => settings.calendarEntityIds),
    );
    final events = isPrivate ? null : ref.watch(weekEventsProvider(monday));
    final week = buildWeek(events?.value ?? const [], monday);
    final info = ref.watch(haInfoProvider);
    const headline = TextStyle(color: Colors.white, fontSize: 24);
    return GestureDetector(
      // Swiping left goes ahead, like turning a page.
      onHorizontalDragEnd: (details) => switch (details.primaryVelocity) {
        final velocity? when velocity < -200 => _go(_weeksAhead + 1),
        final velocity? when velocity > 200 => _go(_weeksAhead - 1),
        _ => null,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              IconButton(
                iconSize: 36,
                tooltip: l10n.previousWeek,
                onPressed: _weeksAhead > 0 ? () => _go(_weeksAhead - 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${l10n.calendarWeek(isoWeek(monday))} · '
                  '${DateFormat.MMMd(locale).format(monday)} – '
                  '${DateFormat.yMMMd(locale).format(sunday)}',
                  textAlign: TextAlign.center,
                  style: headline,
                ),
              ),
              if (_weeksAhead > 0)
                TextButton(
                  onPressed: () => _go(0),
                  child: Text(l10n.today, style: const TextStyle(fontSize: 20)),
                ),
              IconButton(
                iconSize: 36,
                tooltip: l10n.nextWeek,
                onPressed: _weeksAhead < _maxWeeksAhead
                    ? () => _go(_weeksAhead + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          if (isPrivate)
            Expanded(
              child: Center(
                child: Text(
                  l10n.calendarPrivate,
                  style: const TextStyle(color: Colors.white70, fontSize: 22),
                ),
              ),
            )
          else ...[
            if (events?.hasError ?? false)
              Text(
                l10n.calendarUnavailable,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 18),
              ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  for (final (i, dayEvents) in week.indexed)
                    Expanded(
                      child: _Day(
                        date: DateTime(
                          monday.year,
                          monday.month,
                          monday.day + i,
                        ),
                        now: now,
                        events: dayEvents,
                        weather: info.dayOf(
                          DateTime(monday.year, monday.month, monday.day + i),
                        ),
                        colorOf: (event) {
                          final index = calendarIds.indexOf(
                            event.calendarEntityId,
                          );
                          return _calendarColors[(index < 0 ? 0 : index) %
                              _calendarColors.length];
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One day's column: name and date, its weather, then its events.
class _Day extends StatelessWidget {
  const _Day({
    required this.date,
    required this.now,
    required this.events,
    required this.weather,
    required this.colorOf,
  });

  final DateTime date;
  final DateTime now;
  final List<CalendarEvent> events;
  final WeatherDay? weather;
  final Color Function(CalendarEvent event) colorOf;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final isToday = DateUtils.isSameDay(date, now);
    final isPast = date.isBefore(DateTime(now.year, now.month, now.day));
    final weather = this.weather;
    return Opacity(
      opacity: isPast ? 0.55 : 1,
      child: BoardPanel(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              DateFormat.E(locale).format(date),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 18),
            ),
            Center(
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: isToday
                    ? BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      )
                    : null,
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    color: isToday ? theme.colorScheme.onPrimary : Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 32,
              child: weather == null
                  ? null
                  // Shrinks rather than cuts off a wide "-10° / 12°".
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          Icon(
                            weatherIcon(weather.condition),
                            size: 24,
                            color: Colors.white,
                          ),
                          Text(
                            '${degrees(weather.low)} / ${degrees(weather.high)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            const Divider(color: Color(0x33FFFFFF), height: 12),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (final event in events)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: event.isAllDay
                          ? _AllDayEvent(event: event, color: colorOf(event))
                          : _TimedEvent(
                              event: event,
                              color: colorOf(event),
                              time: DateUtils.isSameDay(event.start, date)
                                  ? DateFormat.Hm(locale).format(event.start)
                                  : '…',
                            ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllDayEvent extends StatelessWidget {
  const _AllDayEvent({required this.event, required this.color});

  final CalendarEvent event;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      event.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: Colors.white, fontSize: 16),
    ),
  );
}

class _TimedEvent extends StatelessWidget {
  const _TimedEvent({
    required this.event,
    required this.color,
    required this.time,
  });

  final CalendarEvent event;
  final Color color;
  final String time;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Container(
          width: 4,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                time,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Text(
                event.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
