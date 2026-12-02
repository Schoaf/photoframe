import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../services/synology_photos_client.dart';
import '../../state/display_state.dart';
import '../../state/photos.dart';
import 'calendar_board.dart';
import 'weather_board.dart';

/// Frosted panel the boards are made of - light on the dark, blurred photo.
class BoardPanel extends StatelessWidget {
  const BoardPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0x26FFFFFF),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0x1FFFFFFF)),
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// Weather and calendar in place of the photos - the app's own boards
/// instead of Home Assistant's dashboard. Built only while shown: nothing
/// of them stays in memory behind the photos.
class BoardsScreen extends ConsumerWidget {
  const BoardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final board = ref.watch(displayProvider.select((display) => display.board));
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(child: _Backdrop()),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 20, 32, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: SegmentedButton<InfoBoard>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    textStyle: const TextStyle(fontSize: 20),
                  ),
                  segments: [
                    ButtonSegment(
                      value: InfoBoard.weather,
                      label: Text(l10n.boardWeather),
                      icon: const Icon(Icons.wb_sunny_outlined),
                    ),
                    ButtonSegment(
                      value: InfoBoard.calendar,
                      label: Text(l10n.boardCalendar),
                      icon: const Icon(Icons.calendar_month),
                    ),
                  ],
                  selected: {board},
                  onSelectionChanged: (selection) => ref
                      .read(displayProvider.notifier)
                      .openBoard(selection.first),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: switch (board) {
                  InfoBoard.weather => const WeatherBoard(),
                  InfoBoard.calendar => const CalendarBoard(),
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The frame's current photo, blurred and darkened. A small thumbnail is
/// enough under that much blur.
class _Backdrop extends ConsumerWidget {
  const _Backdrop();

  static const _fallback = DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1B2735), Color(0xFF090A0F)],
      ),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(currentPhotoProvider);
    if (item == null) return _fallback;
    final image = photoImage(
      ref.watch(synologyClientProvider),
      item,
      ThumbnailSize.sm,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        _fallback,
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Image(
            image: image,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        const ColoredBox(color: Color(0x8C000000)),
      ],
    );
  }
}
