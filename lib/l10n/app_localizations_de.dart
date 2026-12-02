// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'PhotoFrame';

  @override
  String get setupTitle => 'PhotoFrame einrichten';

  @override
  String get photosLoadError =>
      'Fotos konnten nicht geladen werden – neuer Versuch läuft.';

  @override
  String get photosEmpty => 'Das Album ist leer.';

  @override
  String get soundOn => 'Ton ein';

  @override
  String get soundOff => 'Ton aus';

  @override
  String get gallery => 'Galerie';

  @override
  String get backToSlideshow => 'Zurück zur Diashow';

  @override
  String galleryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bilder',
      one: '1 Bild',
    );
    return '$_temp0';
  }

  @override
  String get pinEnter => 'PIN eingeben';

  @override
  String get pinWrong => 'Falsche PIN';

  @override
  String get removeDeviceOwner => 'Device Owner entfernen';

  @override
  String get removeDeviceOwnerConfirm =>
      'Danach ist der Kiosk-Modus aus und die App lässt sich deinstallieren. Zum Wiederherstellen ist erneut der adb-Befehl nötig.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get remove => 'Entfernen';

  @override
  String get backToDisplay => 'Zurück zur Anzeige';

  @override
  String get showPhotos => 'Fotos anzeigen';

  @override
  String get showBoards => 'Wetter und Kalender';

  @override
  String get endKiosk => 'Kiosk beenden';

  @override
  String get endKioskHint => 'Bis zum nächsten Start der App';

  @override
  String get deviceOwnerMissing => 'Kein Device Owner – eingeschränkter Kiosk';

  @override
  String get deviceOwnerActive => 'Kiosk-Modus aktiv';

  @override
  String synologyLoginFailed(int code) {
    return 'Anmeldung fehlgeschlagen (Fehler $code).';
  }

  @override
  String synologyError(int code) {
    return 'Synology-Fehler $code';
  }

  @override
  String connectionFailed(String message) {
    return 'Verbindung fehlgeschlagen: $message';
  }

  @override
  String get settingsSaved => 'Einstellungen gespeichert';

  @override
  String get sectionGeneral => 'Allgemein';

  @override
  String get language => 'Sprache';

  @override
  String get languageSystem => 'System';

  @override
  String get startMode => 'Startansicht';

  @override
  String get modePhotos => 'Fotos';

  @override
  String get modeBoards => 'Wetter und Kalender';

  @override
  String get pin => 'PIN für das Menü (4–8 Ziffern)';

  @override
  String get pinInvalid => '4–8 Ziffern';

  @override
  String get sectionPhotos => 'Fotos (Synology Photos)';

  @override
  String get synologyUrl => 'NAS-Adresse';

  @override
  String get user => 'Benutzer';

  @override
  String get password => 'Passwort';

  @override
  String get loadAlbums => 'Alben laden';

  @override
  String get album => 'Album';

  @override
  String albumEntry(String name, int count) {
    return '$name ($count)';
  }

  @override
  String currentAlbum(String name) {
    return 'Album: $name';
  }

  @override
  String slideSeconds(int seconds) {
    return 'Anzeigedauer: $seconds s';
  }

  @override
  String get shuffle => 'Zufällige Reihenfolge';

  @override
  String get haUrl => 'Home-Assistant-Adresse';

  @override
  String get sectionMqtt => 'Home Assistant Steuerung (MQTT)';

  @override
  String get mqttHost => 'MQTT-Broker';

  @override
  String get mqttPort => 'Port';

  @override
  String get deviceName => 'Gerätename in Home Assistant';

  @override
  String get mqttHint =>
      'Das Tablet erscheint in Home Assistant als Gerät mit Bildschirm-Schalter, Modus-Auswahl, Helligkeit und Tasten für „Nächstes Foto“ und „Neu laden“.';

  @override
  String get save => 'Speichern';

  @override
  String get tomorrow => 'Morgen';

  @override
  String idleSeconds(int seconds) {
    return 'Zurück zu den Fotos nach: $seconds s';
  }

  @override
  String get sectionHaInfo => 'Home Assistant';

  @override
  String get haToken => 'Langlebiger Home-Assistant-Token des Tablet-Benutzers';

  @override
  String get weatherEntity => 'Wetter-Entität';

  @override
  String get haInfoHint =>
      'Einen eigenen HA-Benutzer „Tablet“ ohne Administrator-Rechte anlegen und dort unter Profil → Sicherheit ein langlebiges Token erstellen. Hinweise kommen aus dem Sensor sensor.tablet_warnungen (siehe README).';

  @override
  String get synologyWrongPassword => 'Benutzer oder Passwort falsch.';

  @override
  String get synologyNoPermission =>
      'Keine Berechtigung (Fehler 402). Der Benutzer braucht Zugriff auf Synology Photos.';

  @override
  String get synologyTwoFactor =>
      'Der Benutzer verlangt eine 2-Faktor-Anmeldung. Einen Benutzer ohne 2-Faktor verwenden.';

  @override
  String get scanQr => 'QR-Code scannen';

  @override
  String get scanQrHint => 'QR-Code vor die Kamera halten';

  @override
  String get switchCamera => 'Kamera wechseln';

  @override
  String get sectionUpdates => 'App-Updates';

  @override
  String get updateHint =>
      'Die App sucht beim Start und einmal täglich nach einem neueren GitHub-Release und installiert es selbst. Für ein privates Repository ein Fine-grained Token mit Lesezugriff nur auf dieses Repository verwenden (Contents: Read).';

  @override
  String get checkForUpdates => 'Nach Updates suchen';

  @override
  String installedVersion(int code) {
    return 'Installiert: Version $code';
  }

  @override
  String get updateUpToDate => 'Die App ist aktuell.';

  @override
  String get updateInstalling =>
      'Update wird installiert – die App startet gleich neu.';

  @override
  String updateFailed(String message) {
    return 'Update fehlgeschlagen. $message';
  }

  @override
  String updateRepoNotFound(String repo) {
    return 'Repository „$repo“ nicht gefunden. Name prüfen (Besitzer/Name) – bei einem privaten Repository ist ein Token nötig.';
  }

  @override
  String get updateNoRelease =>
      'Das Repository hat noch kein Release. Mit tool/publish_release.sh eines erstellen.';

  @override
  String updateInvalidRelease(String tag) {
    return 'Das neueste Release „$tag“ passt nicht: Es braucht einen Tag wie v1.1.0+2 und die Datei PhotoFrame.apk.';
  }

  @override
  String get updateTokenInvalid =>
      'Das GitHub-Token ist ungültig oder abgelaufen.';

  @override
  String get updateNoAccess =>
      'Kein Zugriff auf das Repository. Das Token braucht Lesezugriff (Contents: Read).';

  @override
  String get updateRateLimited =>
      'GitHub hat zu viele Anfragen gezählt. Später erneut versuchen.';

  @override
  String get updateOffline =>
      'GitHub ist nicht erreichbar. Internetverbindung prüfen.';

  @override
  String updateDownloading(int percent) {
    return 'Update wird geladen … $percent %';
  }

  @override
  String get updateRepo => 'GitHub-Repository';

  @override
  String get githubToken => 'GitHub-Token (nur bei privatem Repository)';

  @override
  String remainingMinutes(int minutes) {
    return 'noch $minutes min';
  }

  @override
  String remainingHours(String time) {
    return 'noch $time h';
  }

  @override
  String get remainingUnknown => 'noch ? min';

  @override
  String get today => 'Heute';

  @override
  String get allDay => 'ganztägig';

  @override
  String get noEvents => 'Heute und morgen keine Termine';

  @override
  String get calendarUnavailable => 'Kalender nicht erreichbar';

  @override
  String get calendars => 'Kalender';

  @override
  String get loadCalendars => 'Kalender laden';

  @override
  String get noCalendars =>
      'Keine Kalender gefunden. Kalender werden in HA unter Geräte & Dienste eingerichtet.';

  @override
  String get loadPlayers => 'Player laden';

  @override
  String get noPlayers => 'Keine Media-Player gefunden.';

  @override
  String get previousTrack => 'Vorheriges Lied';

  @override
  String get playPause => 'Wiedergabe/Pause';

  @override
  String get nextTrack => 'Nächstes Lied';

  @override
  String motionScreenOff(int minutes) {
    return 'Bildschirm aus ohne Bewegung nach: $minutes min';
  }

  @override
  String motionDarkLevel(int level) {
    return 'Dunkel unter Helligkeit: $level';
  }

  @override
  String deviceFinished(String name) {
    return '$name ist fertig';
  }

  @override
  String get finishedFlash => 'Gerät fertig: Bildschirm blinkt mit Meldung';

  @override
  String get finishedSpeech => 'Gerät fertig: Tablet sagt es an';

  @override
  String finishedSpeechVolume(int percent) {
    return 'Lautstärke der Ansage: $percent %';
  }

  @override
  String get speechTest => 'Probe';

  @override
  String get speechSample => 'So laut ist die Ansage';

  @override
  String get motionScreenOffNever => 'Bildschirm aus ohne Bewegung: nie';

  @override
  String get motionHint =>
      'Die Frontkamera erkennt Bewegung – ausgewertet nur am Tablet, nichts wird gespeichert oder gesendet. Bei Bewegung geht der Bildschirm wieder an, außer Home Assistant hat ihn ausgeschaltet. Ist der Raum dunkler als die eingestellte Helligkeit (0–255), zählt keine Bewegung – kleiner = empfindlicher bei wenig Licht.';

  @override
  String get sectionMusic => 'Music Assistant';

  @override
  String get musicStatusOff => 'Player aus';

  @override
  String musicStatusConnecting(String attempt) {
    return 'Player verbindet … (Versuch $attempt)';
  }

  @override
  String musicStatusWaiting(String error) {
    return 'Keine Verbindung, neuer Versuch gleich. Letzter Fehler: $error';
  }

  @override
  String get musicStatusConnected => 'Player verbunden';

  @override
  String musicStatusFailed(String cause) {
    return 'Player fehlgeschlagen: $cause';
  }

  @override
  String get musicStatusUnsupported =>
      'Der Player braucht Android 9 oder neuer.';

  @override
  String get musicServer => 'Music Assistant Server';

  @override
  String get musicHint =>
      'Das Tablet spielt dann selbst als Lautsprecher von Music Assistant, unter dem Gerätenamen aus „Home Assistant Steuerung“, und Music Assistant regelt seine Lautstärke. Als Server reicht der Rechnername, z. B. homeassistant.local (Port 8927). Braucht Android 9 oder neuer.';

  @override
  String get musicPairHint =>
      'Noch nicht gekoppelt. In Music Assistant unter Einstellungen → Player diesen Player öffnen und mit diesem Token koppeln, oder dort die Wiedergabe ohne Kopplung erlauben. Am iPhone die Kamera auf den Text (nicht den QR-Code) richten und den Text kopieren: QR-Codes mit reinem Text öffnet die Kamera nicht.';

  @override
  String get musicStatusUnpaired => 'Player verbunden, aber nicht gekoppelt';

  @override
  String get musicConnect => 'Jetzt verbinden';

  @override
  String get musicResetPairing => 'Kopplung zurücksetzen';

  @override
  String get musicResetPairingConfirm =>
      'Das Tablet meldet sich danach als neues Gerät bei Music Assistant und muss neu gekoppelt werden. Den alten Player kannst du in Music Assistant löschen.';

  @override
  String get musicCauseRefused =>
      'Music Assistant hat die Verbindung abgelehnt';

  @override
  String get musicCauseRejected => 'Der Server hat den Player abgewiesen';

  @override
  String get musicCauseIncompatible =>
      'Die Version von Music Assistant passt nicht';

  @override
  String get musicCauseSetup => 'Der Player konnte nicht starten';

  @override
  String get setupStart => 'Starten';

  @override
  String musicPlayerName(String name) {
    return 'Erscheint in Music Assistant als: $name';
  }

  @override
  String get boardWeather => 'Wetter';

  @override
  String get boardCalendar => 'Kalender';

  @override
  String get hourlyForecast => 'Tagesverlauf';

  @override
  String get dailyForecast => 'Nächste Tage';

  @override
  String get now => 'Jetzt';

  @override
  String highLow(String high, String low) {
    return 'H: $high  T: $low';
  }

  @override
  String uvIndex(String value) {
    return 'UV-Index $value';
  }

  @override
  String get weatherUnavailable => 'Kein Wetter aus Home Assistant';

  @override
  String calendarWeek(int week) {
    return 'KW $week';
  }

  @override
  String get previousWeek => 'Vorige Woche';

  @override
  String get nextWeek => 'Nächste Woche';

  @override
  String get calendarPrivate => 'Privatmodus – Termine ausgeblendet';

  @override
  String weatherCondition(String condition) {
    String _temp0 = intl.Intl.selectLogic(condition, {
      'clear_night': 'Klar',
      'cloudy': 'Bewölkt',
      'exceptional': 'Unwetter',
      'fog': 'Nebel',
      'hail': 'Hagel',
      'lightning': 'Gewitter',
      'lightning_rainy': 'Gewitter und Regen',
      'partlycloudy': 'Teils bewölkt',
      'pouring': 'Starkregen',
      'rainy': 'Regen',
      'snowy': 'Schnee',
      'snowy_rainy': 'Schneeregen',
      'sunny': 'Sonnig',
      'windy': 'Windig',
      'windy_variant': 'Windig und bewölkt',
      'other': '–',
    });
    return '$_temp0';
  }
}
