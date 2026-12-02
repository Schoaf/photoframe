import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../l10n/app_localizations.dart';
import '../../services/ha_client.dart';
import '../../state/ha_info.dart';
import '../../utils/ha_icons.dart';
import 'boards_screen.dart';

/// Hours the course of the day covers, and every how many hours.
const _courseHours = 24;
const _courseStep = 2;

const _rainColor = Color(0xFF81D4FA);

String degrees(num? value) => value == null ? '–' : '${value.round()}°';

/// Like Apple's weather: now on the left, the course of the day and the
/// next days on the right.
class WeatherBoard extends ConsumerStatefulWidget {
  const WeatherBoard({super.key});

  @override
  ConsumerState<WeatherBoard> createState() => _WeatherBoardState();
}

class _WeatherBoardState extends ConsumerState<WeatherBoard> {
  late DateTime _now;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  /// Redraws at each full minute.
  void _tick() {
    _now = DateTime.now();
    _clock = Timer(
      Duration(seconds: 60 - _now.second, milliseconds: -_now.millisecond),
      () {
        if (mounted) setState(_tick);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final info = ref.watch(haInfoProvider);
    final hours = [
      for (final (i, hour) in info.hours.take(_courseHours).indexed)
        if (i % _courseStep == 0) hour,
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        SizedBox(
          width: 340,
          child: BoardPanel(
            child: _Now(now: _now, info: info),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              BoardPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    _Title(l10n.hourlyForecast),
                    if (hours.length < 2)
                      _Note(l10n.weatherUnavailable)
                    else
                      _Course(hours: hours),
                  ],
                ),
              ),
              Expanded(
                child: BoardPanel(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Title(l10n.dailyForecast),
                      if (info.days.isEmpty)
                        _Note(l10n.weatherUnavailable)
                      else
                        Expanded(
                          child: _Days(
                            days: info.days.take(7).toList(),
                            current: info.weather?.temperature,
                            now: _now,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      color: Colors.white70,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      text,
      style: const TextStyle(color: Colors.white70, fontSize: 20),
    ),
  );
}

/// Clock, date, the weather now and today's range.
class _Now extends StatelessWidget {
  const _Now({required this.now, required this.info});

  final DateTime now;
  final HaSnapshot info;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final weather = info.weather;
    final today = info.dayOf(now);
    const white = TextStyle(color: Colors.white);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          DateFormat.Hm(locale).format(now),
          style: white.copyWith(
            fontSize: 96,
            fontWeight: FontWeight.w200,
            height: 1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          DateFormat.MMMMEEEEd(locale).format(now),
          style: white.copyWith(fontSize: 22),
        ),
        const Spacer(),
        if (weather == null)
          _Note(l10n.weatherUnavailable)
        else ...[
          Row(
            spacing: 12,
            children: [
              Icon(
                weatherIcon(weather.condition),
                size: 72,
                color: Colors.white,
              ),
              Text(
                degrees(weather.temperature),
                style: white.copyWith(
                  fontSize: 80,
                  fontWeight: FontWeight.w300,
                  height: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.weatherCondition(weather.condition.replaceAll('-', '_')),
            style: white.copyWith(fontSize: 26),
          ),
          if (today != null)
            Text(
              l10n.highLow(degrees(today.high), degrees(today.low)),
              style: white.copyWith(fontSize: 22),
            ),
          if (weather.uvIndex case final uv?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                l10n.uvIndex('${uv.round()}'),
                style: const TextStyle(color: Colors.white70, fontSize: 20),
              ),
            ),
        ],
      ],
    );
  }
}

/// The next hours side by side: time, symbol, a temperature curve and the
/// rain to expect.
class _Course extends StatelessWidget {
  const _Course({required this.hours});

  final List<WeatherHour> hours;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    Widget row(Widget Function(int i, WeatherHour hour) cell) => Row(
      children: [
        for (final (i, hour) in hours.indexed) Expanded(child: cell(i, hour)),
      ],
    );
    return Column(
      children: [
        row(
          (i, hour) => Text(
            i == 0 ? l10n.now : DateFormat.H(locale).format(hour.time),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
        ),
        const SizedBox(height: 6),
        row(
          (_, hour) =>
              Icon(weatherIcon(hour.condition), size: 34, color: Colors.white),
        ),
        SizedBox(
          height: 84,
          child: CustomPaint(
            size: Size.infinite,
            painter: _CurvePainter([
              for (final hour in hours) hour.temperature?.toDouble(),
            ]),
          ),
        ),
        row(
          (_, hour) => Text(
            switch (hour.precipitation) {
              final mm? when mm > 0 => '${_mm(mm, locale)} mm',
              _ => '',
            },
            textAlign: TextAlign.center,
            style: const TextStyle(color: _rainColor, fontSize: 15),
          ),
        ),
      ],
    );
  }
}

/// Rain in mm, one decimal below 10, in the locale's way.
String _mm(num mm, String locale) =>
    (NumberFormat.decimalPattern(locale)
          ..maximumFractionDigits = mm < 10 ? 1 : 0
          ..minimumFractionDigits = mm < 10 ? 1 : 0)
        .format(mm);

/// The temperatures as a smooth line through the middle of each hour's
/// column, each labelled above its dot.
class _CurvePainter extends CustomPainter {
  _CurvePainter(this.temperatures);

  final List<double?> temperatures;

  static const _labelSpace = 30.0;
  static const _bottomSpace = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final known = temperatures.nonNulls;
    if (known.isEmpty) return;
    final low = known.reduce(min);
    final high = known.reduce(max);
    final span = max(high - low, 1);
    final step = size.width / temperatures.length;
    final top = _labelSpace;
    final height = size.height - _labelSpace - _bottomSpace;
    final points = [
      for (final (i, value) in temperatures.indexed)
        if (value != null)
          Offset(step * (i + 0.5), top + height * (1 - (value - low) / span)),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final (a, b) in [
      for (var i = 1; i < points.length; i++) (points[i - 1], points[i]),
    ]) {
      final mid = (a.dx + b.dx) / 2;
      line.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = const Color(0xFFFFCC80)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final dot = Paint()..color = Colors.white;
    var p = 0;
    for (final value in temperatures) {
      if (value == null) continue;
      final point = points[p++];
      canvas.drawCircle(point, 4, dot);
      final label = TextPainter(
        text: TextSpan(
          text: degrees(value),
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, point - Offset(label.width / 2, label.height + 6));
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      !_listEquals(old.temperatures, temperatures);
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// One row per day: name, symbol, rain, low, the range bar and high.
class _Days extends StatelessWidget {
  const _Days({required this.days, required this.current, required this.now});

  final List<WeatherDay> days;
  final num? current;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final lows = days.map((day) => day.low).nonNulls;
    final highs = days.map((day) => day.high).nonNulls;
    final low = lows.isEmpty ? 0.0 : lows.reduce(min).toDouble();
    final high = highs.isEmpty ? low + 1 : highs.reduce(max).toDouble();
    const style = TextStyle(color: Colors.white, fontSize: 22);
    return Column(
      children: [
        for (final day in days)
          Expanded(
            child: Row(
              spacing: 16,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    DateUtils.isSameDay(day.date, now)
                        ? l10n.today
                        : DateFormat.E(locale).format(day.date),
                    style: style,
                  ),
                ),
                Icon(weatherIcon(day.condition), size: 32, color: Colors.white),
                SizedBox(
                  width: 80,
                  child: Text(switch (day.precipitation) {
                    final mm? when mm > 0 => '${_mm(mm, locale)} mm',
                    _ => '',
                  }, style: const TextStyle(color: _rainColor, fontSize: 17)),
                ),
                SizedBox(
                  width: 52,
                  child: Text(
                    degrees(day.low),
                    textAlign: TextAlign.right,
                    style: style.copyWith(color: Colors.white70),
                  ),
                ),
                Expanded(
                  child: _RangeBar(
                    low: low,
                    high: high,
                    from: day.low?.toDouble(),
                    to: day.high?.toDouble(),
                    current: DateUtils.isSameDay(day.date, now)
                        ? current?.toDouble()
                        : null,
                  ),
                ),
                SizedBox(
                  width: 52,
                  child: Text(degrees(day.high), style: style),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The day's range ([from] to [to]) within the week's ([low] to [high]),
/// coloured from cold to warm; today with a dot at the [current]
/// temperature.
class _RangeBar extends StatelessWidget {
  const _RangeBar({
    required this.low,
    required this.high,
    this.from,
    this.to,
    this.current,
  });

  final double low;
  final double high;
  final double? from;
  final double? to;
  final double? current;

  static const _height = 8.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final span = max(high - low, 1);
      double x(double value) =>
          box.maxWidth * ((value - low) / span).clamp(0.0, 1.0);
      final start = x(from ?? low);
      final end = max(x(to ?? high), start + _height);
      return SizedBox(
        height: 16,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Container(
              height: _height,
              decoration: BoxDecoration(
                color: const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(_height / 2),
              ),
            ),
            Positioned(
              left: start,
              width: end - start,
              child: Container(
                height: _height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_height / 2),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF81D4FA), Color(0xFFFFD54F)],
                  ),
                ),
              ),
            ),
            if (current case final current?)
              Positioned(
                left: x(current) - 8,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black54, width: 3),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
