import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The charge in percent while the tablet runs on its battery; null while it
/// is plugged in (or can't tell).
final unpluggedBatteryProvider = StreamProvider<int?>((ref) {
  final battery = Battery();
  final controller = StreamController<int?>();
  var state = BatteryState.unknown;

  Future<void> report() async {
    if (state != BatteryState.discharging) {
      controller.add(null);
      return;
    }
    controller.add(await battery.batteryLevel);
  }

  final subscription = battery.onBatteryStateChanged.listen((next) {
    state = next;
    report();
  });
  // The level changes without a state change.
  final timer = Timer.periodic(const Duration(minutes: 1), (_) => report());
  ref.onDispose(() {
    timer.cancel();
    subscription.cancel();
    controller.close();
  });
  return controller.stream.distinct();
});
