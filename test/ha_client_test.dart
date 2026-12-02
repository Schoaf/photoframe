import 'package:flutter_test/flutter_test.dart';
import 'package:ha_display/services/ha_client.dart';
import 'package:ha_display/state/ha_info.dart';

void main() {
  group('EntityStore', () {
    test('applies added, changed and removed entities', () {
      final store = EntityStore()
        ..apply({
          'a': {
            'weather.home': {
              's': 'sunny',
              'a': {'temperature': 12, 'humidity': 80},
            },
          },
        })
        ..apply({
          'c': {
            'weather.home': {
              '+': {
                's': 'rainy',
                'a': {'temperature': 9},
              },
              '-': {
                'a': ['humidity'],
              },
            },
          },
        });

      final weather = store.entities['weather.home']!;
      expect(weather.state, 'rainy');
      expect(weather.attributes, {'temperature': 9});

      store.apply({
        'r': ['weather.home'],
      });
      expect(store.entities, isEmpty);
    });
  });

  test('parses the current weather', () {
    final weather = parseWeather(
      const HaEntity('partlycloudy', {
        'temperature': 12.4,
        'temperature_unit': '°C',
      }),
    )!;
    expect(weather.condition, 'partlycloudy');
    expect(weather.temperature, 12.4);
    expect(parseWeather(const HaEntity('unavailable', {})), isNull);
  });

  test('keeps the daily forecast from today on', () {
    final now = DateTime(2026, 11, 2, 14);
    final days = parseDays([
      {
        'datetime': DateTime(2026, 11, 1, 12).toUtc().toIso8601String(),
        'condition': 'cloudy',
      },
      {
        'datetime': DateTime(2026, 11, 2, 12).toUtc().toIso8601String(),
        'condition': 'rainy',
        'temperature': 9,
        'templow': 3,
        'precipitation': 4.2,
      },
      {
        'datetime': DateTime(2026, 11, 3, 12).toUtc().toIso8601String(),
        'condition': 'sunny',
        'temperature': 15,
        'templow': 4,
      },
      {'datetime': 'no date', 'condition': 'sunny'},
    ], now);
    expect(days.map((day) => day.condition), ['rainy', 'sunny']);
    expect(days.first.date, DateTime(2026, 11, 2));
    expect(days.first.precipitation, 4.2);
    final snapshot = HaSnapshot(days: days);
    expect(snapshot.dayOf(DateTime(2026, 11, 3, 20))?.high, 15);
    expect(snapshot.dayOf(DateTime(2026, 11, 3, 20))?.low, 4);
    expect(snapshot.dayOf(DateTime(2026, 11, 9)), isNull);
    expect(parseDays(null, now), isEmpty);
  });

  test('keeps the hourly forecast from the current hour on', () {
    final now = DateTime(2026, 11, 2, 14, 40);
    final hours = parseHours([
      for (var hour = 13; hour < 17; hour++)
        {
          'datetime': DateTime(2026, 11, 2, hour).toUtc().toIso8601String(),
          'condition': 'cloudy',
          'temperature': hour - 5,
          'precipitation': 0.3,
        },
    ], now);
    expect(hours.map((hour) => hour.time.hour), [14, 15, 16]);
    expect(hours.first.temperature, 9);
    expect(hours.first.precipitation, 0.3);
  });

  test('reads the warnings list of the template sensor', () {
    final warnings = parseWarnings(
      const HaEntity('2', {
        'warnungen': [
          {
            'id': 'binary_sensor.waschmaschine_fertig',
            'name': 'Waschmaschine ist fertig',
            'icon': 'mdi:washing-machine',
          },
          {'id': 'binary_sensor.roborock_wasser', 'name': null},
          {
            'id': 'lock.tuer,sensor.tuer_battery',
            'name': 'Türschloss',
            'details': ['Batterie nicht erreichbar', '', 3, 'Problem'],
          },
          {'name': 'ohne id'},
        ],
      }),
    );
    expect(warnings.map((warning) => warning.name), [
      'Waschmaschine ist fertig',
      'binary_sensor.roborock_wasser',
      'Türschloss',
    ]);
    expect(warnings.first.details, isEmpty);
    expect(warnings.last.details, ['Batterie nicht erreichbar', 'Problem']);
    expect(parseWarnings(null), isEmpty);
  });

  test('builds the websocket URL from the dashboard URL', () {
    expect(
      HaClient.websocketUri('http://ha.local:8123/lovelace/0?x').toString(),
      'ws://ha.local:8123/api/websocket',
    );
    expect(
      HaClient.websocketUri('https://ha.example.com/dash').toString(),
      'wss://ha.example.com/api/websocket',
    );
  });

  test('a dismissed warning returns at midnight', () {
    const washer = HaWarning(id: 'washer', name: 'Waschmaschine');
    const robot = HaWarning(id: 'robot', name: 'Roborock');
    final evening = DateTime(2026, 11, 3, 22);
    final dismissed = DismissedWarnings()..dismiss('washer', evening);

    expect(dismissed.visible([washer, robot], evening), [robot]);
    expect(dismissed.visible([robot], evening), [robot]);
    expect(dismissed.visible([washer, robot], DateTime(2026, 11, 3, 23, 59)), [
      robot,
    ]);
    expect(dismissed.visible([washer, robot], DateTime(2026, 11, 4)), [
      washer,
      robot,
    ]);
  });

  test('reads the charging devices', () {
    final charging = parseCharging(
      const HaEntity('0', {
        'ladend': [
          {'name': 'Staubsauger', 'ladung': '73', 'icon': 'mdi:robot-vacuum'},
          {'name': 'Telefon', 'ladung': 120},
          {'name': 'ohne Ladung', 'ladung': null},
          {'ladung': 10},
        ],
      }),
    );
    expect(charging.map((device) => device.name), ['Staubsauger', 'Telefon']);
    expect(charging.first.level, 73);
    expect(charging.last.level, 100);
    expect(parseCharging(null), isEmpty);
  });

  test('a dismissed battery returns the next time it charges', () {
    const phone = ChargingDevice(name: 'Telefon', level: 50);
    const car = ChargingDevice(name: 'Auto', level: 20);
    final dismissed = DismissedCharging()..dismiss('Telefon');

    expect(dismissed.visible([phone, car]), [car]);
    expect(dismissed.visible([car]), [car]);
    expect(dismissed.visible([phone, car]), [phone, car]);
  });

  test('only an appliance leaving at its end counts as finished', () {
    final now = DateTime(2026, 11, 5, 12);
    final washer = RunningDevice(
      name: 'Waschmaschine',
      end: now.add(const Duration(minutes: 2)),
    );
    final dryer = RunningDevice(
      name: 'Trockner',
      end: now.add(const Duration(hours: 1)),
    );
    const roborock = RunningDevice(name: 'Roborock', progress: 97);
    const unknown = RunningDevice(name: 'Unbekannt');
    final finished = FinishedDevices();

    expect(finished.update([washer, dryer, roborock, unknown], now), isEmpty);
    expect(finished.update([washer, dryer, roborock, unknown], now), isEmpty);
    expect(finished.update([], now), ['Waschmaschine', 'Roborock']);
    expect(finished.update([], now), isEmpty);
  });

  group('running devices', () {
    final now = DateTime(2026, 11, 1, 12);

    test('reads the laufend attribute', () {
      final running = parseRunning(
        HaEntity('0', {
          'laufend': [
            {
              'name': 'Waschmaschine',
              'icon': 'mdi:washing-machine',
              'ende': now
                  .add(const Duration(minutes: 42))
                  .toUtc()
                  .toIso8601String(),
              'fortschritt': '58',
              'eigenschaften': [
                {'name': 'Programm', 'wert': 'Baumwolle', 'einheit': null},
                {'name': 'Temperatur', 'wert': '40', 'einheit': '°C'},
                {'name': 'ohne Wert'},
              ],
            },
            {'name': 'Roborock', 'start': null, 'fortschritt': 40},
            {'ende': 'ohne Namen'},
          ],
        }),
      );
      expect(running.map((device) => device.name), [
        'Waschmaschine',
        'Roborock',
      ]);
      expect(running.first.remaining(now), const Duration(minutes: 42));
      expect(running.first.fraction(now), closeTo(0.58, 0.001));
      expect(running.first.properties.map((property) => property.name), [
        'Programm',
        'Temperatur',
      ]);
      expect(running.first.properties.last.unit, '°C');
      expect(running.last.properties, isEmpty);
      expect(parseRunning(null), isEmpty);
    });

    test('estimates the remaining time from start and progress', () {
      final roborock = RunningDevice(
        name: 'Roborock',
        start: now.subtract(const Duration(minutes: 20)),
        progress: 40,
      );
      expect(roborock.remaining(now), const Duration(minutes: 30));
    });

    test('derives the bar from start and end without progress', () {
      final dryer = RunningDevice(
        name: 'Trockner',
        start: now.subtract(const Duration(minutes: 30)),
        end: now.add(const Duration(minutes: 90)),
      );
      expect(dryer.fraction(now), closeTo(0.25, 0.001));
    });

    test('past its end the time is unknown and the bar full', () {
      final now = DateTime(2026, 11, 6, 12);
      final dryer = RunningDevice(
        name: 'Trockner',
        end: now.subtract(const Duration(minutes: 10)),
        start: now.subtract(const Duration(hours: 2)),
        progress: 92,
      );
      expect(dryer.isOverdue(now), isTrue);
      expect(dryer.remaining(now), isNull);
      expect(dryer.fraction(now), 1);
      expect(dryer.isNearlyDone(now), isTrue);
    });
  });
}
