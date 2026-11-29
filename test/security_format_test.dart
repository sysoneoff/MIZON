import 'dart:convert';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizon/core/database/repository.dart';
import 'package:mizon/core/security/security_service.dart';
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
  test('new backup authenticates version and bounded work factor', () async {
    final encrypted = await repo.security.encryptPassword([
      4,
      5,
      6,
    ], 'a strong test password');
    expect(utf8.decode(encrypted.take(8).toList()), 'MIZONB02');
    expect(
      ByteData.sublistView(encrypted, 8, 12).getUint32(0, Endian.big),
      600000,
    );
    ByteData.sublistView(encrypted, 8, 12).setUint32(0, 1, Endian.big);
    await expectLater(
      repo.security.decryptPassword(encrypted, 'a strong test password'),
      throwsFormatException,
    );
  });
  test(
    'legacy authenticated backup is read without silently changing its format',
    () async {
      final salt = SecurityService.randomBytes(16),
          nonce = SecurityService.randomBytes(12),
          aad = [...utf8.encode('MIZONB01'), ...salt];
      final key = await repo.security.derive(
        'legacy secure password',
        salt,
        workFactor: 310000,
      );
      final box = await AesGcm.with256bits().encrypt(
        [8, 9],
        secretKey: key,
        nonce: nonce,
        aad: aad,
      );
      final envelope = [...aad, ...nonce, ...box.cipherText, ...box.mac.bytes];
      expect(
        await repo.security.decryptPassword(envelope, 'legacy secure password'),
        [8, 9],
      );
    },
  );
  test('successful old PIN verification upgrades its work factor', () async {
    final salt = SecurityService.randomBytes(16),
        key = await repo.security.derive('583921', salt, workFactor: 310000);
    await repo.security.storage.write(
      key: 'pin.${repo.scope}',
      value: jsonEncode({
        'salt': base64Encode(salt),
        'hash': base64Encode(await key.extractBytes()),
      }),
    );
    expect(await repo.security.verifyPin(repo.scope, '583921'), true);
    final metadata =
        jsonDecode(
              (await repo.security.storage.read(key: 'pin.${repo.scope}'))!,
            )
            as Map;
    expect(metadata['iterations'], 600000);
  });
  test(
    'wall-clock changes cannot bypass an active monotonic PIN lockout',
    () async {
      var elapsed = 100000;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            SecurityService.channel,
            (call) async => call.method == 'uptime' ? elapsed : null,
          );
      await repo.security.setPin(repo.scope, '583921');
      await repo.security.storage.write(
        key: 'attempts.${repo.scope}',
        value: jsonEncode({
          'count': 5,
          'until': 0,
          'lastMono': 99000,
          'untilMono': 129000,
        }),
      );
      await expectLater(
        repo.security.verifyPin(repo.scope, '583921'),
        throwsStateError,
      );
      elapsed = 130000;
      expect(await repo.security.verifyPin(repo.scope, '583921'), true);
    },
  );
  test('device reboot retains a conservative PIN cooldown', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SecurityService.channel,
          (call) async => call.method == 'uptime' ? 500 : null,
        );
    await repo.security.setPin(repo.scope, '583921');
    await repo.security.storage.write(
      key: 'attempts.${repo.scope}',
      value: jsonEncode({
        'count': 5,
        'until': 0,
        'lastMono': 99000,
        'untilMono': 129000,
      }),
    );
    await expectLater(
      repo.security.verifyPin(repo.scope, '583921'),
      throwsStateError,
    );
    final metadata =
        jsonDecode(
              (await repo.security.storage.read(
                key: 'attempts.${repo.scope}',
              ))!,
            )
            as Map;
    expect(metadata['untilMono'], 30500);
  });
}
