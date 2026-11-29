import 'package:flutter_test/flutter_test.dart';
import 'package:ha_display/services/nas_certificate.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<NasCertificateOverrides> overrides(String url) async {
    SharedPreferences.setMockInitialValues({'synology_url': url});
    return NasCertificateOverrides(await SharedPreferences.getInstance());
  }

  test(
    'remembers the first certificate of the NAS and only accepts it',
    () async {
      final nas = await overrides('https://nas.lan:5001');
      expect(nas.isAccepted([1, 2, 3], 'nas.lan'), isTrue);
      expect(nas.isAccepted([1, 2, 3], 'nas.lan'), isTrue);
      expect(nas.isAccepted([4, 5, 6], 'nas.lan'), isFalse);
    },
  );

  test('keeps the normal check for other hosts', () async {
    final nas = await overrides('https://nas.lan:5001');
    expect(nas.isAccepted([1, 2, 3], 'example.com'), isFalse);
  });

  test('starts over for a new NAS address', () async {
    final nas = await overrides('https://nas.lan:5001');
    nas.isAccepted([1, 2, 3], 'nas.lan');
    SharedPreferences.setMockInitialValues({
      'synology_url': 'https://192.168.1.10:5001',
      'nas_certificate': 'nas.lan x',
    });
    final moved = NasCertificateOverrides(
      await SharedPreferences.getInstance(),
    );
    expect(moved.isAccepted([4, 5, 6], '192.168.1.10'), isTrue);
  });
}
