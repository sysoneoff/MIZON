import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'app/app.dart';
import 'app/providers.dart';
import 'core/database/database.dart';
import 'core/database/repository.dart';
import 'core/security/security_service.dart';
import 'core/services/notification_service.dart';
import 'core/widgets/components.dart';
import 'core/theme/design_system.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Inter',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  FlutterError.onError = (details) {
    if (kDebugMode) FlutterError.presentError(details);
  };
  runApp(const _Bootstrap());
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late Future<(MizonRepository, Map<String, String?>, bool)> startup =
      _initialize();
  Future<(MizonRepository, Map<String, String?>, bool)> _initialize() async {
    final security = SecurityService(),
        root = await getApplicationSupportDirectory();
    final directory = Directory('${root.path}/mizon');
    await directory.create(recursive: true);
    if (Platform.isIOS) {
      await SecurityService.channel.invokeMethod<void>('excludeBackup', {
        'path': directory.path,
      });
    }
    final key = await security.masterKey();
    final db = await MizonDatabase.encrypted(
      File('${directory.path}/mizon.db'),
      key,
    );
    final repo = MizonRepository(db, directory, security);
    await repo.initialize();
    final settings = <String, String?>{};
    for (final name in [
      'language',
      'theme',
      'reduce_motion',
      'hide_balance',
      'screenshot',
      'date_format',
      'number_format',
      'week_start',
      'financial_day',
    ]) {
      settings[name] = await repo.setting(name, scope: 'app');
    }
    await security.protectScreen(settings['screenshot'] == 'true');
    try {
      await SecurityService.channel.invokeMethod<void>('excludeBackup', {
        'path': directory.path,
      });
    } catch (_) {
      /* Android manifest and iOS exclusion protect application data. */
    }
    return (
      repo,
      settings,
      repo.profileId != null && await security.hasPin(repo.scope),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: startup,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        final (repo, settings, locked) = snapshot.data!;
        return ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            localeProvider.overrideWith((ref) => settings['language'] ?? 'uz'),
            themeProvider.overrideWith((ref) => settings['theme'] ?? 'system'),
            reduceMotionProvider.overrideWith(
              (ref) => settings['reduce_motion'] == 'true',
            ),
            hiddenBalanceProvider.overrideWith(
              (ref) => settings['hide_balance'] == 'true',
            ),
            lockedProvider.overrideWith((ref) => locked),
            formatPreferencesProvider.overrideWith(
              (ref) => settings.map((k, v) => MapEntry(k, v ?? '')),
            ),
            notificationProvider.overrideWithValue(NotificationService()),
          ],
          child: const MizonApp(),
        );
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: mizonTheme(Brightness.light),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(size: 72),
                  const SizedBox(height: 24),
                  const Text(
                    'MIZON',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (snapshot.hasError) ...[
                    const Text(
                      'Lokal bazani xavfsiz ochib bo‘lmadi. Ma’lumotlar almashtirilmadi.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => setState(() => startup = _initialize()),
                      child: const Text('Qayta urinish'),
                    ),
                  ] else
                    const CircularProgressIndicator(),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
