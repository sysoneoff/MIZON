import 'dart:convert';
import 'dart:math';
import 'dart:isolate';
import 'dart:typed_data' show Endian;
import 'package:cryptography/cryptography.dart';
import 'package:crypto/crypto.dart' as digest;
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class DeviceDataGrant {
  final String _token;
  const DeviceDataGrant._(this._token);
}

class SecurityService {
  static const channel = MethodChannel('uz.sysone.mizon/privacy');
  final FlutterSecureStorage storage;
  final LocalAuthentication biometrics;
  static const iterations = 600000;
  final _deviceGrants = <String, ({String signature, int expiry})>{};
  SecurityService({
    FlutterSecureStorage? storage,
    LocalAuthentication? biometrics,
  }) : storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(encryptedSharedPreferences: true),
             iOptions: IOSOptions(
               accessibility: KeychainAccessibility.first_unlock_this_device,
             ),
           ),
       biometrics = biometrics ?? LocalAuthentication();

  static final _clock = Stopwatch()..start();
  Future<int> monotonicMillis() async {
    try {
      return await channel.invokeMethod<int>('uptime') ??
          _clock.elapsedMilliseconds;
    } on MissingPluginException {
      return _clock.elapsedMilliseconds;
    }
  }

  static Uint8List randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List.generate(length, (_) => random.nextInt(256)),
    );
  }

  Future<Uint8List> masterKey() async {
    const label = 'mizon.master.v1';
    final existing = await storage.read(key: label);
    if (existing != null) {
      final key = base64Decode(existing);
      if (key.length != 32) {
        throw StateError('Invalid protected encryption key');
      }
      return key;
    }
    final key = randomBytes(32);
    await storage.write(key: label, value: base64Encode(key));
    return key;
  }

  Future<SecretKey> derive(
    String password,
    List<int> salt, {
    int workFactor = iterations,
  }) async {
    if (workFactor < 100000 || workFactor > 2000000) {
      throw const FormatException('Unsupported password work factor');
    }
    final bytes = await Isolate.run(() async {
      final key = await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: workFactor,
        bits: 256,
      ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
      return key.extractBytes();
    });
    return SecretKey(bytes);
  }

  Future<void> setPin(String scope, String pin) async {
    if (!RegExp(r'^\d{6,12}$').hasMatch(pin)) {
      throw ArgumentError('PIN must contain 6–12 digits');
    }
    final salt = randomBytes(16);
    final key = await derive(pin, salt);
    await storage.write(
      key: 'pin.$scope',
      value: jsonEncode({
        'salt': base64Encode(salt),
        'hash': base64Encode(await key.extractBytes()),
        'iterations': iterations,
      }),
    );
    await storage.delete(key: 'attempts.$scope');
  }

  Future<bool> hasPin(String scope) async =>
      await storage.containsKey(key: 'pin.$scope');
  Future<bool> verifyPin(String scope, String pin) async {
    final attemptsText = await storage.read(key: 'attempts.$scope');
    final attempts = attemptsText == null
        ? <String, dynamic>{}
        : jsonDecode(attemptsText) as Map<String, dynamic>;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final mono = await monotonicMillis();
    if ((attempts['count'] as int? ?? 0) >= 5 &&
        mono < (attempts['lastMono'] as int? ?? 0)) {
      final count = attempts['count'] as int;
      final cooldown = (30 * (1 << (count - 5).clamp(0, 7))).clamp(30, 3600);
      await storage.write(
        key: 'attempts.$scope',
        value: jsonEncode({
          ...attempts,
          'lastMono': mono,
          'untilMono': mono + cooldown * 1000,
        }),
      );
      throw StateError('Too many attempts. Try again later.');
    }
    if (attempts['untilMono'] != null
        ? (attempts['untilMono'] as int) > mono
        : (attempts['until'] as int? ?? 0) > now) {
      throw StateError('Too many attempts. Try again later.');
    }
    final saved = await storage.read(key: 'pin.$scope');
    if (saved == null) return true;
    final data = jsonDecode(saved) as Map<String, dynamic>;
    final expected = base64Decode(data['hash'] as String);
    final actual = await (await derive(
      pin,
      base64Decode(data['salt'] as String),
      workFactor: data['iterations'] as int? ?? 310000,
    )).extractBytes();
    var difference = expected.length ^ actual.length;
    for (var i = 0; i < expected.length && i < actual.length; i++) {
      difference |= expected[i] ^ actual[i];
    }
    if (difference == 0) {
      if (data['iterations'] != iterations) await setPin(scope, pin);
      await storage.delete(key: 'attempts.$scope');
      return true;
    }
    final count = (attempts['count'] as int? ?? 0) + 1;
    final lockSeconds = count < 5
        ? 0
        : (30 * (1 << (count - 5).clamp(0, 7))).clamp(30, 3600);
    await storage.write(
      key: 'attempts.$scope',
      value: jsonEncode({
        'count': count,
        'until': now + lockSeconds * 1000,
        'lastMono': mono,
        'untilMono': mono + lockSeconds * 1000,
      }),
    );
    return false;
  }

  Future<String> _deviceSignature(List<String> profileIds) async {
    final ids = [...profileIds]..sort(), items = <String, String?>{};
    for (final id in ids) {
      items[id] = await storage.read(key: 'pin.$id');
    }
    return digest.sha256.convert(utf8.encode(jsonEncode(items))).toString();
  }

  Future<DeviceDataGrant> authorizeDeviceData(
    List<String> profileIds,
    Map<String, String> pins,
  ) async {
    String? stable;
    for (var pass = 0; pass < 2; pass++) {
      final before = await _deviceSignature(profileIds);
      for (final id in profileIds) {
        if (await hasPin(id)) {
          final pin = pins[id];
          if (pin == null || !await verifyPin(id, pin)) {
            throw StateError('A protected profile PIN was not verified');
          }
        }
      }
      final after = await _deviceSignature(profileIds);
      if (before == after) {
        stable = after;
        break;
      }
    }
    if (stable == null) {
      throw StateError(
        'Profile protection changed; authorize the profiles again',
      );
    }
    final now = await monotonicMillis();
    _deviceGrants.removeWhere((_, grant) => grant.expiry < now);
    final token = base64UrlEncode(randomBytes(32));
    _deviceGrants[token] = (signature: stable, expiry: now + 300000);
    return DeviceDataGrant._(token);
  }

  Future<void> requireDeviceDataAccess(
    List<String> profileIds,
    DeviceDataGrant? grant, {
    bool automatic = false,
  }) async {
    final signature = await _deviceSignature(profileIds);
    if (automatic) {
      if (await storage.read(key: 'auto_backup_authorization') != signature) {
        throw StateError(
          'Authorize all protected profiles again to resume automatic backup',
        );
      }
      return;
    }
    var protected = false;
    for (final id in profileIds) {
      if (await hasPin(id)) protected = true;
    }
    if (!protected) return;
    final approved = grant == null ? null : _deviceGrants[grant._token],
        now = await monotonicMillis();
    if (approved == null ||
        approved.expiry < now ||
        approved.signature != signature) {
      throw StateError(
        'Full-device data access requires all protected profile PINs',
      );
    }
  }

  Future<void> rememberAutomaticAccess(
    List<String> profileIds,
    DeviceDataGrant grant,
  ) async {
    await requireDeviceDataAccess(profileIds, grant);
    await storage.write(
      key: 'auto_backup_authorization',
      value: await _deviceSignature(profileIds),
    );
  }

  Future<bool> automaticDeviceAccessValid(List<String> profileIds) async =>
      await storage.read(key: 'auto_backup_authorization') ==
      await _deviceSignature(profileIds);

  Future<void> removePin(String scope) => storage.delete(key: 'pin.$scope');
  Future<bool> authenticate(String reason) async {
    if (!await biometrics.isDeviceSupported()) return false;
    return biometrics.authenticate(
      localizedReason: reason,
      options: const AuthenticationOptions(
        biometricOnly: true,
        stickyAuth: true,
      ),
    );
  }

  Future<void> protectScreen(bool enabled) async {
    try {
      await channel.invokeMethod<void>('protect', {'enabled': enabled});
    } on MissingPluginException {
      /* host tests */
    }
  }

  Future<void> obscuredPreview(bool enabled) async {
    try {
      await channel.invokeMethod<void>('obscure', {'enabled': enabled});
    } on MissingPluginException {
      /* host tests */
    }
  }

  /// Envelope: fixed authenticated header + version + salt + nonce + ciphertext + tag.
  /// AES-GCM and PBKDF2 are standard implementations from package:cryptography.
  Future<Uint8List> encryptPassword(List<int> bytes, String password) async {
    if (password.length < 10 || password.length > 1024) {
      throw ArgumentError('Use 10–1024 password characters');
    }
    final salt = randomBytes(16), nonce = randomBytes(12);
    final work = ByteData(4)..setUint32(0, iterations, Endian.big);
    final header = [
      ...utf8.encode('MIZONB02'),
      ...work.buffer.asUint8List(),
      ...salt,
    ];
    final keyBytes = await (await derive(password, salt)).extractBytes();
    return Isolate.run(() async {
      final box = await AesGcm.with256bits().encrypt(
        bytes,
        secretKey: SecretKey(keyBytes),
        nonce: nonce,
        aad: header,
      );
      return Uint8List.fromList([
        ...header,
        ...nonce,
        ...box.cipherText,
        ...box.mac.bytes,
      ]);
    });
  }

  Future<Uint8List> decryptPassword(List<int> bytes, String password) async {
    if (bytes.length < 52 || bytes.length > 300 * 1024 * 1024) {
      throw const FormatException('Invalid MIZON backup');
    }
    final version = utf8.decode(bytes.take(8).toList(), allowMalformed: true);
    late List<int> salt, nonce, aad, cipher;
    late int factor;
    if (version == 'MIZONB01') {
      factor = 310000;
      salt = bytes.sublist(8, 24);
      nonce = bytes.sublist(24, 36);
      aad = bytes.sublist(0, 24);
      cipher = bytes.sublist(36, bytes.length - 16);
    } else if (version == 'MIZONB02' && bytes.length >= 56) {
      factor = ByteData.sublistView(
        Uint8List.fromList(bytes),
        8,
        12,
      ).getUint32(0, Endian.big);
      salt = bytes.sublist(12, 28);
      nonce = bytes.sublist(28, 40);
      aad = bytes.sublist(0, 28);
      cipher = bytes.sublist(40, bytes.length - 16);
    } else {
      throw const FormatException('Unsupported MIZON backup version');
    }
    final keyBytes = await (await derive(
      password,
      salt,
      workFactor: factor,
    )).extractBytes();
    return Isolate.run(
      () async => Uint8List.fromList(
        await AesGcm.with256bits().decrypt(
          SecretBox(
            cipher,
            nonce: nonce,
            mac: Mac(bytes.sublist(bytes.length - 16)),
          ),
          secretKey: SecretKey(keyBytes),
          aad: aad,
        ),
      ),
    );
  }

  Future<Uint8List> seal(
    List<int> bytes,
    List<int> key, {
    required String context,
  }) async {
    return Isolate.run(() async {
      final box = await AesGcm.with256bits().encrypt(
        bytes,
        secretKey: SecretKey(key),
        nonce: randomBytes(12),
        aad: utf8.encode(context),
      );
      return Uint8List.fromList([
        ...box.nonce,
        ...box.mac.bytes,
        ...box.cipherText,
      ]);
    });
  }

  Future<Uint8List> unseal(
    List<int> bytes,
    List<int> key, {
    required String context,
  }) async {
    if (bytes.length < 28) {
      throw const FormatException('Corrupt encrypted attachment');
    }
    return Isolate.run(
      () async => Uint8List.fromList(
        await AesGcm.with256bits().decrypt(
          SecretBox(
            bytes.sublist(28),
            nonce: bytes.sublist(0, 12),
            mac: Mac(bytes.sublist(12, 28)),
          ),
          secretKey: SecretKey(key),
          aad: utf8.encode(context),
        ),
      ),
    );
  }
}
