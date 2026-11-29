import 'dart:io';
import 'package:integration_test/integration_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mizon/app/app.dart';
import 'package:mizon/app/providers.dart';
import 'package:mizon/core/database/database.dart';
import 'package:mizon/core/database/repository.dart';
import 'package:mizon/core/security/security_service.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('device SQLCipher, platform key store, real save and offline UI', (
    tester,
  ) async {
    final security = SecurityService(),
        root = await getApplicationSupportDirectory();
    final directory = Directory(
      '${root.path}/mizon-device-test-${DateTime.now().millisecondsSinceEpoch}',
    );
    await directory.create();
    final key = await security.masterKey(),
        file = File('${directory.path}/device.db');
    final db = await MizonDatabase.encrypted(file, key),
        repo = MizonRepository(db, directory, security);
    try {
      await repo.initialize();
      await repo.createProfile(
        name: 'Device QA',
        type: 'personal',
        baseCode: 'UZS',
        walletName: 'QA Cash',
        openingMinor: 1000000,
      );
      final wallet = (await repo.wallets()).single['id'] as String,
          category = await repo.categoryId('food'),
          samples = <int>[];
      for (var i = 0; i < 20; i++) {
        final clock = Stopwatch()..start();
        await repo.saveTransaction(
          TransactionInput(
            kind: 'expense',
            title: 'Device QA $i',
            walletId: wallet,
            categoryId: category,
            amountMinor: 100,
            date: DateTime.now(),
          ),
        );
        clock.stop();
        samples.add(clock.elapsedMicroseconds);
      }
      await repo.db.integrity();
      expect((await repo.wallets()).single['balance'], 998000);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            localeProvider.overrideWith((ref) => 'en'),
          ],
          child: const MizonApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Total balance'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await repo.db.run('PRAGMA wal_checkpoint(TRUNCATE)');
      expect(
        String.fromCharCodes((await file.readAsBytes()).take(16)),
        isNot('SQLite format 3\u0000'),
      );
      samples.sort();
      binding.reportData = {
        'sqlcipher': (await repo.db.rows(
          'PRAGMA cipher_version',
        )).single.values.first,
        'save_median_ms': samples[10] / 1000,
        'save_p95_ms': samples[18] / 1000,
        'sample_count': 20,
        'build_mode':
            'debug; native correctness check, not a release benchmark',
        'device_os': Platform.operatingSystem,
        'device_os_version': Platform.operatingSystemVersion,
        'scope':
            'Fresh native encrypted database; full 100k host stress is a separate test. Cold-start, reboot and packet-capture require the device audit protocol.',
      };
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      await repo.dispose();
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  });
}
