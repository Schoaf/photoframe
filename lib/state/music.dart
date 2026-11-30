import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/music_player.dart';
import 'settings.dart';

/// [pairingToken] is set once the player asked to be paired.
typedef MusicPlayerState = ({
  MusicPlayerStatus status,
  String detail,
  String? pairingToken,
});

class MusicPlayerStateNotifier extends Notifier<MusicPlayerState> {
  @override
  MusicPlayerState build() =>
      (status: MusicPlayerStatus.off, detail: '', pairingToken: null);

  void setStatus(MusicPlayerStatus status, String detail) => state = (
    status: status,
    detail: detail,
    pairingToken: state.pairingToken,
  );

  void setPairingToken(String? token) =>
      state = (status: state.status, detail: state.detail, pairingToken: token);
}

final musicPlayerStateProvider =
    NotifierProvider<MusicPlayerStateNotifier, MusicPlayerState>(
      MusicPlayerStateNotifier.new,
    );

/// The paired Bluetooth devices, as the player reports them.
class AudioOutputsNotifier extends Notifier<List<BluetoothOutput>> {
  @override
  List<BluetoothOutput> build() => const [];

  void set(List<BluetoothOutput> outputs) {
    if (!listEquals(outputs, state)) state = outputs;
  }
}

final audioOutputsProvider =
    NotifierProvider<AudioOutputsNotifier, List<BluetoothOutput>>(
      AudioOutputsNotifier.new,
    );

/// Runs while the display exists (watched there); follows the settings.
final musicPlayerProvider = Provider<MusicPlayer>((ref) {
  final notifier = ref.read(musicPlayerStateProvider.notifier);
  final player = MusicPlayer(
    onStatus: notifier.setStatus,
    onPairingToken: notifier.setPairingToken,
    onAudioOutputs: ref.read(audioOutputsProvider.notifier).set,
  );
  player.audioOutputs().then(ref.read(audioOutputsProvider.notifier).set);
  ref.listen(
    settingsProvider.select((settings) => settings.audioOutput),
    (_, choice) => player.setAudioOutput(choice),
    fireImmediately: true,
  );
  ref.onDispose(() {
    player.configure(server: '', name: '');
    player.dispose();
  });
  ref.listen(
    settingsProvider.select(
      (settings) => (settings.musicServer, settings.deviceName),
    ),
    (_, next) async {
      final (server, name) = next;
      if (!await player.configure(server: server, name: name)) {
        notifier.setStatus(MusicPlayerStatus.unsupported, '');
      }
    },
    fireImmediately: true,
  );
  return player;
});
