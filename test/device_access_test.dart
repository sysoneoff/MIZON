import 'package:flutter_test/flutter_test.dart';
import 'package:mizon/core/database/repository.dart';
import 'package:mizon/core/security/security_service.dart';
import 'package:mizon/core/services/backup_service.dart';
import 'test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MizonRepository repo;
  setUp(() async {
    repo = await testRepository();
  });
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SecurityService.channel, null);
    await cleanRepository(repo);
  });
  Future<(String, String)> protectSecond() async {
    final first = repo.scope;
    final second = await repo.createProfile(
      name: 'Protected family',
      type: 'family',
      baseCode: 'UZS',
      walletName: 'Private cash',
      openingMinor: 12345,
    );
    await repo.security.setPin(second, '583921');
    await repo.switchProfile(first);
    return (first, second);
  }

  test(
    'an unlocked profile cannot export another PIN-protected profile through full backup',
    () async {
      final profiles = await protectSecond(),
          service = BackupService(repo),
          ids = await service.deviceProfileIds();
      await expectLater(
        service.create('a strong backup password'),
        throwsStateError,
      );
      await expectLater(
        repo.security.authorizeDeviceData(ids, {}),
        throwsStateError,
      );
      final grant = await repo.security.authorizeDeviceData(ids, {
        profiles.$2: '583921',
      });
      final bytes = await service.create(
            'a strong backup password',
            grant: grant,
          ),
          preview = await service.preview(bytes, 'a strong backup password');
      expect(preview.profiles, 2);
    },
  );
  test(
    'automatic full backup approval is revoked by PIN or profile changes',
    () async {
      final profiles = await protectSecond(),
          service = BackupService(repo),
          ids = await service.deviceProfileIds();
      final grant = await repo.security.authorizeDeviceData(ids, {
        profiles.$2: '583921',
      });
      await repo.security.rememberAutomaticAccess(ids, grant);
      expect(await service.automaticAccessValid(), true);
      await repo.security.setPin(profiles.$2, '942815');
      expect(await service.automaticAccessValid(), false);
      await expectLater(
        service.create('a strong backup password', automatic: true),
        throwsStateError,
      );
      await expectLater(
        service.create('a strong backup password', grant: grant),
        throwsStateError,
      );
    },
  );
  test('device data grants expire against monotonic uptime', () async {
    final profiles = await protectSecond(), service = BackupService(repo);
    var uptime = 1000;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SecurityService.channel,
          (call) async => call.method == 'uptime' ? uptime : null,
        );
    final ids = await service.deviceProfileIds(),
        grant = await repo.security.authorizeDeviceData(ids, {
          profiles.$2: '583921',
        });
    uptime = 400000;
    await expectLater(
      service.create('a strong backup password', grant: grant),
      throwsStateError,
    );
  });
  test(
    'restore cannot overwrite a newly protected target without its PIN approval',
    () async {
      final service = BackupService(repo),
          bytes = await service.create('a strong backup password'),
          preview = await service.preview(bytes, 'a strong backup password');
      await repo.security.setPin(repo.scope, '583921');
      await expectLater(service.restore(preview), throwsStateError);
      expect(await repo.totalBalance(), 100000000);
      await repo.db.integrity();
    },
  );
}
