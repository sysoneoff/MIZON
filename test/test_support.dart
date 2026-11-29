import 'dart:io';
import 'dart:typed_data';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mizon/core/database/database.dart';
import 'package:mizon/core/database/repository.dart';
import 'package:mizon/core/security/security_service.dart';

Future<MizonRepository> testRepository({int opening = 100000000}) async {
  FlutterSecureStorage.setMockInitialValues({});
  loadCipherLibrary();
  final directory = await Directory.systemTemp.createTemp('mizon-test-');
  final security = SecurityService(), key = await security.masterKey();
  final db = MizonDatabase(
    NativeDatabase.memory(
      setup: (raw) => configureCipher(raw, Uint8List.fromList(key)),
    ),
  );
  final repo = MizonRepository(db, directory, security);
  await repo.initialize();
  await repo.createProfile(
    name: 'Test owner',
    type: 'personal',
    baseCode: 'UZS',
    walletName: 'Cash',
    openingMinor: opening,
  );
  return repo;
}

Future<void> cleanRepository(MizonRepository repo) async {
  await repo.dispose();
  if (await repo.directory.exists()) {
    await repo.directory.delete(recursive: true);
  }
}
