import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/battery.dart';

/// Top right, only while the frame has no power: a battery with its charge.
class BatteryBadge extends ConsumerWidget {
  const BatteryBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final percent = ref.watch(unpluggedBatteryProvider).value;
    if (percent == null) return const SizedBox.shrink();
    final isLow = percent <= 20;
    final color = isLow ? Colors.redAccent : Colors.white;
    return Positioned(
      top: 16,
      right: 16,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_icon(percent), color: color, size: 28),
                const SizedBox(width: 4),
                Text(
                  '$percent %',
                  style: TextStyle(color: color, fontSize: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static IconData _icon(int percent) => switch (percent) {
    > 95 => Icons.battery_full,
    > 80 => Icons.battery_6_bar,
    > 65 => Icons.battery_5_bar,
    > 50 => Icons.battery_4_bar,
    > 35 => Icons.battery_3_bar,
    > 20 => Icons.battery_2_bar,
    > 5 => Icons.battery_1_bar,
    _ => Icons.battery_alert,
  };
}
