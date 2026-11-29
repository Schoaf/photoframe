import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';
import 'screens/display_screen.dart';
import 'screens/settings_form.dart';
import 'services/kiosk.dart';
import 'services/nas_certificate.dart';
import 'state/mqtt.dart';
import 'state/music.dart';
import 'state/settings.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The tablet has 2 GB RAM: keep only a few decoded photos - the current
  // one, the next and a gallery page - instead of Flutter's 100 MB.
  PaintingBinding.instance.imageCache
    ..maximumSize = 60
    ..maximumSizeBytes = 40 << 20;
  // Every HTTP client, also the image cache's, so https to the NAS works.
  HttpOverrides.global = NasCertificateOverrides(
    await SharedPreferences.getInstance(),
  );
  final settings = await loadSettings();
  final deviceId = await loadDeviceId();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // Also after "Kiosk beenden": starting the app again means kiosk again.
  try {
    await const Kiosk().startLock();
  } on PlatformException {
    // Not lockable yet - stays a normal full-screen app.
  }
  runApp(
    ProviderScope(
      overrides: [
        settingsProvider.overrideWith(() => SettingsNotifier(settings)),
        deviceIdProvider.overrideWithValue(deviceId),
        isSetupDoneProvider.overrideWith(
          () => IsSetupDoneNotifier(isDone: settings.isConfigured),
        ),
      ],
      child: const HaDisplayApp(),
    ),
  );
}

class HaDisplayApp extends ConsumerWidget {
  const HaDisplayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    // Also during the first setup, so the speaker can be paired then.
    ref.watch(musicPlayerProvider);
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: switch (settings.languageCode) {
        final code? => Locale(code),
        null => null,
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: ref.watch(isSetupDoneProvider)
          ? const DisplayScreen()
          : const _SetupScreen(),
    );
  }
}

/// Whether the first setup is over. Saving doesn't end it - "Start" does,
/// so the settings stay open while they're being filled in.
class IsSetupDoneNotifier extends Notifier<bool> {
  IsSetupDoneNotifier({required this.isDone});

  final bool isDone;

  @override
  bool build() => isDone;

  void finish() => state = true;
}

final isSetupDoneProvider = NotifierProvider<IsSetupDoneNotifier, bool>(
  () => IsSetupDoneNotifier(isDone: false),
);

/// First start: nothing to show yet.
class _SetupScreen extends ConsumerStatefulWidget {
  const _SetupScreen();

  @override
  ConsumerState<_SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<_SetupScreen> {
  var _section = SettingsSection.general;

  void _show(SettingsSection section) => setState(() => _section = section);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.setupTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              // Saved photos or dashboard plus a PIN.
              onPressed: ref.watch(settingsProvider).isConfigured
                  ? ref.read(isSetupDoneProvider.notifier).finish
                  : null,
              icon: const Icon(Icons.play_arrow),
              label: Text(l10n.setupStart),
            ),
          ),
        ],
      ),
      body: Row(
        children: [
          SizedBox(
            width: AppSizes.menuPaneWidth,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: settingsSectionTiles(
                l10n,
                selected: _section,
                onSelect: _show,
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: SettingsForm(section: _section, onShowSection: _show),
          ),
        ],
      ),
    );
  }
}
