import 'dart:io';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:crypto/crypto.dart';
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizon/core/database/repository.dart';
import 'package:mizon/core/services/backup_service.dart';
import 'package:mizon/core/services/file_service.dart';
import 'test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MizonRepository repo;
  setUp(() async {
    repo = await testRepository();
  });
  tearDown(() async => cleanRepository(repo));
  test('master key is random, 256 bit, and stable in secure storage', () async {
    final key = await repo.security.masterKey();
    expect(key.length, 32);
    expect(await repo.security.masterKey(), key);
    expect(key.toSet().length, greaterThan(10));
  });
  test('PIN verifies without storing plaintext', () async {
    await repo.security.setPin(repo.scope, '583921');
    expect(await repo.security.verifyPin(repo.scope, '583921'), true);
    expect(await repo.security.verifyPin(repo.scope, '111111'), false);
    final data = await repo.security.storage.read(key: 'pin.${repo.scope}');
    expect(data!.contains('583921'), false);
  });
  test('PIN brute-force lock persists', () async {
    await repo.security.setPin(repo.scope, '583921');
    for (var i = 0; i < 5; i++) {
      expect(await repo.security.verifyPin(repo.scope, '111111'), false);
    }
    await expectLater(
      repo.security.verifyPin(repo.scope, '583921'),
      throwsStateError,
    );
  });
  test('short PIN rejected', () async {
    await expectLater(
      repo.security.setPin(repo.scope, '1234'),
      throwsArgumentError,
    );
  });
  test('short backup password rejected', () async {
    await expectLater(
      repo.security.encryptPassword([1, 2, 3], 'short'),
      throwsArgumentError,
    );
  });
  test('password envelope roundtrip and randomized salts/nonces', () async {
    final first = await repo.security.encryptPassword([
      1,
      2,
      3,
    ], 'correct test password');
    final second = await repo.security.encryptPassword([
      1,
      2,
      3,
    ], 'correct test password');
    expect(first, isNot(second));
    expect(
      await repo.security.decryptPassword(first, 'correct test password'),
      [1, 2, 3],
    );
  });
  test('wrong backup password is authenticated failure', () async {
    final bytes = await repo.security.encryptPassword([
      1,
      2,
      3,
    ], 'correct test password');
    await expectLater(
      repo.security.decryptPassword(bytes, 'wrong test password'),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });
  test('modified ciphertext is rejected', () async {
    final bytes = await repo.security.encryptPassword([
      1,
      2,
      3,
    ], 'correct test password');
    bytes[37] ^= 1;
    await expectLater(
      repo.security.decryptPassword(bytes, 'correct test password'),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });
  test('truncated and unknown backup formats rejected before KDF', () async {
    for (final bytes in [Uint8List(0), Uint8List(30), Uint8List(200)]) {
      await expectLater(
        repo.security.decryptPassword(bytes, 'password'),
        throwsFormatException,
      );
    }
  });
  test('attachment AAD prevents swapping files between transactions', () async {
    final key = await repo.security.masterKey(),
        sealed = await repo.security.seal(
          [10, 20, 30],
          key,
          context: 'attachment-a',
        );
    expect(await repo.security.unseal(sealed, key, context: 'attachment-a'), [
      10,
      20,
      30,
    ]);
    await expectLater(
      repo.security.unseal(sealed, key, context: 'attachment-b'),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });
  test(
    'encrypted full backup restores profiles, settings, ledger and attachments',
    () async {
      final wallet = (await repo.wallets()).single['id'] as String;
      final tx = await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Before backup',
          walletId: wallet,
          categoryId: await repo.categoryId('food'),
          amountMinor: 12345,
          date: DateTime.now(),
        ),
      );
      await repo.setSetting('sample', 'persisted');
      final id = newId(),
          clear = Uint8List.fromList([37, 80, 68, 70, 45, 49, 46, 55, 10]),
          folder = Directory('${repo.directory.path}/attachments');
      await folder.create();
      final sealed = await repo.security.seal(
        clear,
        await repo.security.masterKey(),
        context: id,
      );
      await File('${folder.path}/$id.sec').writeAsBytes(sealed);
      await repo.db.insert('attachments', {
        'id': id,
        'profile_id': repo.scope,
        'transaction_id': tx,
        'filename': 'receipt.pdf',
        'mime': 'application/pdf',
        'path': 'attachments/$id.sec',
        'size_bytes': clear.length,
        'sha256': sha256.convert(clear).toString(),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      final service = BackupService(repo),
          bytes = await BackupService(repo).create('correct test password');
      await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'After backup',
          walletId: wallet,
          categoryId: await repo.categoryId('food'),
          amountMinor: 555,
          date: DateTime.now(),
        ),
      );
      final preview = await service.preview(bytes, 'correct test password');
      expect(preview.profiles, 1);
      expect(preview.transactions, 2);
      expect(preview.attachments, 1);
      await service.restore(preview);
      expect(
        (await repo.transactions()).where((t) => t['title'] == 'After backup'),
        isEmpty,
      );
      expect(await repo.setting('sample'), 'persisted');
      expect(
        (await repo.totals(DateTime(1900), DateTime(2200)))['expense'],
        12345,
      );
      final restored = (await repo.records('attachments')).single;
      expect(await LocalFileService(repo).attachment(restored), clear);
      await repo.db.integrity();
    },
  );
  test(
    'restore rollback preserves existing data when a journal is damaged',
    () async {
      final wallet = (await repo.wallets()).single['id'] as String;
      await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Keep me',
          walletId: wallet,
          categoryId: await repo.categoryId('food'),
          amountMinor: 100,
          date: DateTime.now(),
        ),
      );
      final service = BackupService(repo),
          bytes = await BackupService(repo).create('correct test password'),
          preview = await service.preview(
            await BackupService(repo).create('correct test password'),
            'correct test password',
          );
      expect(bytes, isNotEmpty);
      final tables = preview.payload['tables'] as Map;
      final entries = tables['ledger_entries'] as List;
      (entries.last as Map)['book_minor'] =
          (entries.last as Map)['book_minor'] + 1;
      await expectLater(service.restore(preview), throwsA(anything));
      expect((await repo.transactions(query: 'Keep me')).length, 1);
      await repo.db.integrity();
    },
  );
  test('CSV export escapes formulas and preserves amount strings', () async {
    final wallet = (await repo.wallets()).single['id'] as String;
    await repo.saveTransaction(
      TransactionInput(
        kind: 'expense',
        title: '=HYPERLINK("bad")',
        walletId: wallet,
        categoryId: await repo.categoryId('food'),
        amountMinor: 12345,
        date: DateTime.now(),
      ),
    );
    final bytes = await LocalFileService(
      repo,
    ).exportTransactions('csv', DateTime(1900), DateTime(2200));
    expect(String.fromCharCodes(bytes), contains("'=HYPERLINK"));
    expect(String.fromCharCodes(bytes), contains('123.45'));
  });
  test('XLSX import/export uses local workbook and date mapping', () async {
    final wallet = (await repo.wallets()).single['id'] as String;
    await repo.saveTransaction(
      TransactionInput(
        kind: 'expense',
        title: 'Lunch',
        walletId: wallet,
        categoryId: await repo.categoryId('food'),
        amountMinor: 12345,
        date: DateTime.now(),
      ),
    );
    final service = LocalFileService(repo),
        bytes = await service.exportTransactions(
          'xlsx',
          DateTime(1900),
          DateTime(2200),
        ),
        rows = await service.readImport('test.xlsx', bytes);
    expect(rows.first.first, 'date');
    expect(rows.any((r) => r.contains('Lunch')), true);
  });
  test('import batch is atomic and can be undone', () async {
    final wallet = (await repo.wallets()).single['id'] as String,
        food = await repo.categoryId('food');
    final rows = const ImportEngine().preview(
      [
        ['2026-01-01', 'Imported', '5.50', 'expense'],
      ],
      {'date': 0, 'title': 1, 'amount': 2, 'kind': 3},
      Currency.uzs,
    );
    final service = LocalFileService(repo),
        batch = await service.commitImport('test.csv', rows, wallet, food);
    expect((await repo.transactions(query: 'Imported')).length, 1);
    await service.undoImport(batch);
    expect((await repo.transactions(query: 'Imported')), isEmpty);
    await repo.db.integrity();
  });
}
