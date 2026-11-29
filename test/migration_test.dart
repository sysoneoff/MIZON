import 'dart:io';
import 'dart:ffi';
import 'dart:isolate';
import 'package:sqlite3/open.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizon/core/database/database.dart';
import 'package:mizon/core/database/schema.dart';
import 'package:mizon/core/security/security_service.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('v1 encrypted database upgrades without losing user data', () async {
    loadCipherLibrary();
    final directory = await Directory.systemTemp.createTemp('mizon-migration-'),
        file = File('${directory.path}/v1.db'),
        key = SecurityService.randomBytes(32);
    final raw = sqlite3.open(file.path);
    configureCipher(raw, key);
    for (final statement in schemaMigrations[1]!) {
      raw.execute(statement);
    }
    raw.execute(
      "INSERT INTO currencies VALUES('UZS',2,'UZS'); INSERT INTO profiles(id,name,type,base_currency,created_at) VALUES('p','Preserve owner','personal','UZS',0)",
    );
    raw.execute(
      "INSERT INTO accounts(id,profile_id,name,kind,currency_code) VALUES('cash','p','Cash','asset','UZS'),('equity','p','Opening equity','equity','UZS'),('expense','p','Food','expense','UZS'); INSERT INTO wallets(id,profile_id,account_id,currency_code,name,type,color) VALUES('w','p','cash','UZS','Cash','cash',4281425141);",
    );
    raw.execute(
      "INSERT INTO transactions(id,profile_id,kind,title,happened_at,local_date,created_at) VALUES('opening','p','opening','Opening',0,'2026-01-01',0),('spend','p','expense','Preserved expense',1,'2026-01-02',1);",
    );
    raw.execute(
      "INSERT INTO ledger_entries(id,profile_id,transaction_id,account_id,currency_code,minor,book_minor,rate_snapshot) VALUES('o1','p','opening','cash','UZS',100000,100000,'1/1'),('o2','p','opening','equity','UZS',-100000,-100000,'1/1'),('e1','p','spend','expense','UZS',100,100,'1/1'),('e2','p','spend','cash','UZS',-100,-100,'1/1'); UPDATE transactions SET status='posted';",
    );
    raw.execute('PRAGMA user_version=1');
    raw.dispose();
    final db = await MizonDatabase.encrypted(file, key);
    expect(
      (await db.rows("SELECT name FROM profiles WHERE id='p'")).single['name'],
      'Preserve owner',
    );
    expect(
      (await db.rows('PRAGMA user_version')).single.values.first,
      db.schemaVersion,
    );
    expect(
      (await db.rows(
        "SELECT minor FROM account_balances WHERE account_id='cash'",
      )).single['minor'],
      99900,
    );
    expect(
      (await db.rows(
        "SELECT title FROM transactions WHERE id='spend'",
      )).single['title'],
      'Preserved expense',
    );
    await db.integrity();
    await db.close();
    final bytes = await file.readAsBytes();
    expect(
      String.fromCharCodes(bytes.take(16)),
      isNot('SQLite format 3\u0000'),
    );
    await directory.delete(recursive: true);
  });
  test('configured executor exposes the real SQLCipher version', () async {
    // Guard behavior is also exercised with the real cipher in all repository tests.
    final key = SecurityService.randomBytes(32);
    final db = MizonDatabase(
      NativeDatabase.memory(setup: (raw) => configureCipher(raw, key)),
    );
    expect((await db.rows('PRAGMA cipher_version')), isNotEmpty);
    await db.close();
  });
  test(
    'plain system SQLite is rejected before any user data can be written',
    () async {
      final rejected = await Isolate.run(() {
        open.overrideFor(
          OperatingSystem.linux,
          () => DynamicLibrary.open('libsqlite3.so.0'),
        );
        final raw = sqlite3.openInMemory();
        try {
          configureCipher(raw, SecurityService.randomBytes(32));
          return false;
        } on StateError {
          return true;
        } finally {
          raw.dispose();
        }
      });
      expect(rejected, true);
    },
  );
  test(
    'failed version upgrade rolls back earlier DDL and retains version',
    () async {
      loadCipherLibrary();
      final directory = await Directory.systemTemp.createTemp(
            'mizon-rollback-',
          ),
          file = File('${directory.path}/v1.db'),
          key = SecurityService.randomBytes(32);
      final raw = sqlite3.open(file.path);
      configureCipher(raw, key);
      for (final statement in schemaMigrations[1]!) {
        raw.execute(statement);
      }
      raw.execute(
        "INSERT INTO currencies VALUES('UZS',2,'UZS'); INSERT INTO profiles(id,name,type,base_currency,created_at) VALUES('p','Keep owner','personal','UZS',0)",
      );
      raw.execute('CREATE TABLE audit_history(value TEXT)');
      raw.execute('PRAGMA user_version=1');
      raw.dispose();
      final db = await MizonDatabase.encrypted(file, key);
      await expectLater(db.rows('SELECT 1'), throwsA(anything));
      await db.close();
      final check = sqlite3.open(file.path);
      configureCipher(check, key);
      expect(check.select('PRAGMA user_version').single.values.first, 1);
      expect(
        check
            .select(
              "SELECT count(*) n FROM sqlite_master WHERE name='tx_title_search'",
            )
            .single['n'],
        0,
      );
      expect(
        check.select("SELECT name FROM profiles WHERE id='p'").single['name'],
        'Keep owner',
      );
      check.dispose();
      await directory.delete(recursive: true);
    },
  );
  test('unknown future schema fails rather than resetting data', () async {
    loadCipherLibrary();
    final directory = await Directory.systemTemp.createTemp('mizon-future-'),
        file = File('${directory.path}/future.db'),
        key = SecurityService.randomBytes(32);
    final raw = sqlite3.open(file.path);
    configureCipher(raw, key);
    raw.execute('PRAGMA user_version=999');
    raw.execute('CREATE TABLE preserved(value TEXT)');
    raw.execute("INSERT INTO preserved VALUES('keep')");
    raw.dispose();
    final db = await MizonDatabase.encrypted(file, key);
    await expectLater(db.rows('SELECT 1'), throwsA(anything));
    await db.close();
    final check = sqlite3.open(file.path);
    configureCipher(check, key);
    expect(check.select('SELECT value FROM preserved').single['value'], 'keep');
    check.dispose();
    await directory.delete(recursive: true);
  });
}
