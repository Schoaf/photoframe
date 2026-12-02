import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ha_display/l10n/app_localizations.dart';
import 'package:ha_display/screens/boards/calendar_board.dart';
import 'package:ha_display/screens/boards/weather_board.dart';
import 'package:ha_display/services/ha_calendar.dart';
import 'package:ha_display/services/ha_client.dart';
import 'package:ha_display/state/calendar.dart';
import 'package:ha_display/state/ha_info.dart';
import 'package:ha_display/state/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHaInfo extends HaInfoNotifier {
  _FakeHaInfo(this.snapshot);

  final HaSnapshot snapshot;

  @override
  HaSnapshot build() => snapshot;
}

final _now = DateTime.now();
final _today = DateTime(_now.year, _now.month, _now.day);

DateTime _day(int offset) =>
    DateTime(_today.year, _today.month, _today.day + offset);

final _weather = HaSnapshot(
  weather: const WeatherNow(condition: 'partlycloudy', temperature: -0.4),
  days: [
    for (var i = 0; i < 7; i++)
      WeatherDay(
        date: _day(i),
        condition: i.isEven ? 'rainy' : 'sunny',
        high: 8 + i,
        low: 1 + i,
        precipitation: i.isEven ? 2.5 : 0,
      ),
  ],
  hours: [
    for (var i = 0; i < 24; i++)
      WeatherHour(
        time: DateTime(_now.year, _now.month, _now.day, _now.hour + i),
        condition: 'cloudy',
        temperature: 4 + (i % 8),
        precipitation: i == 4 ? 0.6 : 0,
      ),
  ],
);

/// The boards at the size they get on the 1280×800 tablet.
Future<void> _pump(
  WidgetTester tester,
  Widget board, {
  List<CalendarEvent> events = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        haInfoProvider.overrideWith(() => _FakeHaInfo(_weather)),
        settingsProvider.overrideWith(
          () => SettingsNotifier(
            const Settings(calendarEntityIds: ['calendar.wir']),
          ),
        ),
        weekEventsProvider.overrideWith((ref, monday) async => events),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            // The boards' room below the tabs.
            padding: const EdgeInsets.fromLTRB(32, 88, 32, 24),
            child: board,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('the weather fits: now, the course of the day, next days', (
    tester,
  ) async {
    await _pump(tester, const WeatherBoard());
    expect(tester.takeException(), isNull);
    expect(find.text('0°'), findsOneWidget);
    expect(find.text('Teils bewölkt'), findsOneWidget);
    expect(find.text('Jetzt'), findsOneWidget);
    expect(find.text('Heute'), findsOneWidget);
    expect(find.text('0,6 mm'), findsOneWidget);
    expect(find.text('2,5 mm'), findsWidgets);
  });

  testWidgets('the calendar shows the week with weather and events', (
    tester,
  ) async {
    await _pump(
      tester,
      const CalendarBoard(),
      events: [
        CalendarEvent(
          title: 'Zahnarzt',
          start: _today.add(const Duration(hours: 15)),
          end: _today.add(const Duration(hours: 16)),
          isAllDay: false,
          calendarEntityId: 'calendar.wir',
        ),
        CalendarEvent(
          title: 'Feiertag mit einem sehr langen Namen, der umbricht',
          start: _today,
          end: _day(1),
          isAllDay: true,
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Zahnarzt'), findsOneWidget);
    expect(find.text('15:00'), findsOneWidget);
    expect(find.textContaining('KW ${isoWeek(_now)}'), findsOneWidget);
    // Today's weather in today's column.
    expect(find.text('1° / 8°'), findsOneWidget);

    await tester.tap(find.byTooltip('Nächste Woche'));
    await tester.pump();
    expect(find.text('Zahnarzt'), findsNothing);
    expect(find.textContaining('KW'), findsOneWidget);
    expect(find.text('Heute'), findsOneWidget);
  });
}
