import 'package:flutter_test/flutter_test.dart';
import 'package:ha_display/services/ha_calendar.dart';

void main() {
  final now = DateTime(2026, 11, 1, 14);

  CalendarEvent at(String title, int day, int hour, {int hours = 1}) =>
      CalendarEvent(
        title: title,
        start: DateTime(2026, 11, day, hour),
        end: DateTime(2026, 11, day, hour + hours),
        isAllDay: false,
      );

  CalendarEvent allDay(String title, int day) => CalendarEvent(
    title: title,
    start: DateTime(2026, 11, day),
    end: DateTime(2026, 11, day + 1),
    isAllDay: true,
  );

  test('parses timed and all-day events', () {
    final timed = CalendarEvent.fromJson({
      'summary': 'Zahnarzt',
      'start': {'dateTime': '2026-11-01T15:30:00+01:00'},
      'end': {'dateTime': '2026-11-01T16:00:00+01:00'},
    })!;
    expect(timed.isAllDay, isFalse);
    expect(timed.start, DateTime.parse('2026-11-01T14:30:00Z').toLocal());

    final day = CalendarEvent.fromJson({
      'summary': 'Müll',
      'start': {'date': '2026-11-02'},
      'end': {'date': '2026-11-03'},
    })!;
    expect(day.isAllDay, isTrue);
    expect(day.start, DateTime(2026, 11, 2));
  });

  test('today without past events, all-day first, then tomorrow', () {
    final agenda = buildAgenda([
      at('Vorbei', 1, 9),
      at('Zahnarzt', 1, 15),
      allDay('Papier', 1),
      at('Elternsprechtag', 2, 8),
      at('Übermorgen', 3, 8),
    ], now);

    expect(agenda.map((day) => day.isToday), [true, false]);
    expect(agenda[0].events.map((event) => event.title), [
      'Papier',
      'Zahnarzt',
    ]);
    expect(agenda[1].events.map((event) => event.title), ['Elternsprechtag']);
  });

  test('shows at most six entries', () {
    final agenda = buildAgenda([
      for (var hour = 15; hour < 20; hour++) at('Heute $hour', 1, hour),
      for (var hour = 8; hour < 12; hour++) at('Morgen $hour', 2, hour),
    ], now);

    expect(agenda[0].events, hasLength(5));
    expect(agenda[1].events, hasLength(1));
  });

  group('week', () {
    test('starts on Monday', () {
      expect(weekStart(DateTime(2026, 11, 1, 14)), DateTime(2026, 10, 26));
      expect(weekStart(DateTime(2026, 11, 2)), DateTime(2026, 11, 2));
      expect(weekStart(DateTime(2026, 11, 8, 23)), DateTime(2026, 11, 2));
    });

    test('numbers weeks after ISO 8601', () {
      expect(isoWeek(DateTime(2026, 12, 2)), 49);
      // 1 January 2027 is a Friday - it still belongs to 2026's week 53.
      expect(isoWeek(DateTime(2027, 1, 1)), 53);
      expect(isoWeek(DateTime(2027, 1, 4)), 1);
      // Past the switch to summer time.
      expect(isoWeek(DateTime(2026, 4, 2)), 14);
    });

    test('puts each event on its days, all-day first', () {
      final monday = DateTime(2026, 11, 2);
      final trip = CalendarEvent(
        title: 'Urlaub',
        start: DateTime(2026, 11, 4),
        end: DateTime(2026, 11, 7),
        isAllDay: true,
      );
      final night = CalendarEvent(
        title: 'Nachtdienst',
        start: DateTime(2026, 11, 5, 22),
        end: DateTime(2026, 11, 6, 6),
        isAllDay: false,
      );
      final week = buildWeek([
        at('Zahnarzt', 4, 15),
        trip,
        at('Turnen', 4, 9),
        night,
        allDay('Müll', 8),
        allDay('Nächste Woche', 9),
      ], monday);
      expect(week, hasLength(7));
      List<String> titles(int day) => [for (final e in week[day]) e.title];
      expect(titles(0), isEmpty);
      expect(titles(2), ['Urlaub', 'Turnen', 'Zahnarzt']);
      expect(titles(3), ['Urlaub', 'Nachtdienst']);
      expect(titles(4), ['Urlaub', 'Nachtdienst']);
      expect(titles(5), isEmpty);
      expect(titles(6), ['Müll']);
    });

    test('remembers the calendar of an event', () {
      final event = CalendarEvent.fromJson({
        'summary': 'Feiertag',
        'start': {'date': '2026-12-08'},
        'end': {'date': '2026-12-09'},
      }, calendarEntityId: 'calendar.feiertage')!;
      expect(event.calendarEntityId, 'calendar.feiertage');
    });
  });
}
