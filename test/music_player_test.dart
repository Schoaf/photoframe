import 'package:flutter_test/flutter_test.dart';
import 'package:ha_display/services/music_player.dart';

void main() {
  test('the native state names the status and its cause', () {
    expect(parseStatus('connected'), (MusicPlayerStatus.connected, ''));
    expect(parseStatus('failed: Unauthorized'), (
      MusicPlayerStatus.failed,
      'Unauthorized',
    ));
    expect(parseStatus('something new'), (MusicPlayerStatus.failed, ''));
  });
}
