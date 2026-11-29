import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Accepts the NAS's self-signed certificate: the first one it shows is
/// remembered, and from then on only that one (trust on first use). Other
/// hosts keep the normal check.
class NasCertificateOverrides extends HttpOverrides {
  NasCertificateOverrides(this._prefs);

  final SharedPreferences _prefs;

  static const _urlKey = 'synology_url';
  static const _pinKey = 'nas_certificate';

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..badCertificateCallback = (certificate, host, _) =>
            isAccepted(certificate.der, host);

  /// True for the NAS's remembered certificate, or its first one.
  bool isAccepted(List<int> der, String host) {
    final nasHost = Uri.tryParse(_prefs.getString(_urlKey) ?? '')?.host;
    if (nasHost == null || nasHost.isEmpty || host != nasHost) return false;
    final pin = '$host ${sha256.convert(der)}';
    final stored = _prefs.getString(_pinKey);
    // A new NAS address starts over.
    if (stored == null || !stored.startsWith('$host ')) {
      _prefs.setString(_pinKey, pin);
      return true;
    }
    return stored == pin;
  }
}
