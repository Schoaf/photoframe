import 'package:flutter/services.dart';

/// What the Music Assistant player is doing, as the native side reports it.
enum MusicPlayerStatus {
  off,
  connecting,
  waiting,
  unpaired,
  connected,
  failed,
  unsupported,
}

/// A paired Bluetooth device the music can play on.
class BluetoothOutput {
  const BluetoothOutput({
    required this.address,
    required this.name,
    required this.isConnected,
  });

  factory BluetoothOutput.fromMap(Map<Object?, Object?> map) => BluetoothOutput(
    address: map['address'] as String,
    name: map['name'] as String,
    isConnected: map['isConnected'] as bool,
  );

  final String address;
  final String name;
  final bool isConnected;

  @override
  bool operator ==(Object other) =>
      other is BluetoothOutput &&
      other.address == address &&
      other.name == name &&
      other.isConnected == isConnected;

  @override
  int get hashCode => Object.hash(address, name, isConnected);
}

List<BluetoothOutput> _outputs(Object? list) => [
  for (final map in (list as List<Object?>? ?? const []))
    BluetoothOutput.fromMap(map! as Map<Object?, Object?>),
];

/// Dart side of the native Music Assistant player (android/.../MusicPlayer.kt).
class MusicPlayer {
  MusicPlayer({
    required void Function(MusicPlayerStatus status, String detail) onStatus,
    required void Function(String? token) onPairingToken,
    required void Function(List<BluetoothOutput> outputs) onAudioOutputs,
    this.channel = const MethodChannel('ha_display/music'),
  }) {
    channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'state':
          final (status, detail) = parseStatus(call.arguments as String);
          onStatus(status, detail);
        case 'pairingToken':
          onPairingToken(call.arguments as String?);
        case 'audioOutputs':
          onAudioOutputs(_outputs(call.arguments));
      }
    });
  }

  final MethodChannel channel;

  /// An empty [server] stops the player; false on Android below 9.
  Future<bool> configure({
    required String server,
    required String name,
  }) async =>
      await channel.invokeMethod<bool>('configure', {
        'server': server,
        'name': name,
      }) ??
      false;

  /// The token to pair the player in Music Assistant, once it asked for it.
  Future<String?> pairingToken() =>
      channel.invokeMethod<String>('pairingToken');

  /// Tries now instead of after the next wait.
  Future<void> connect() => channel.invokeMethod<void>('connect');

  /// A new identity: Music Assistant sees a new device, to be paired again.
  Future<void> resetPairing() => channel.invokeMethod<void>('resetPairing');

  /// The paired Bluetooth devices; changes come through `onAudioOutputs`.
  Future<List<BluetoothOutput>> audioOutputs() async =>
      _outputs(await channel.invokeMethod<List<Object?>>('audioOutputs'));

  /// See `Settings.audioOutput`.
  Future<void> setAudioOutput(String choice) =>
      channel.invokeMethod<void>('setAudioOutput', {'choice': choice});

  void dispose() => channel.setMethodCallHandler(null);
}

/// `failed: Unauthorized` → failed with its cause.
(MusicPlayerStatus, String) parseStatus(String state) {
  final (name, detail) = switch (state.indexOf(':')) {
    -1 => (state, ''),
    final i => (state.substring(0, i), state.substring(i + 1).trim()),
  };
  final status =
      MusicPlayerStatus.values.asNameMap()[name] ?? MusicPlayerStatus.failed;
  return (status, detail);
}
