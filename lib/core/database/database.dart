import 'dart:ffi';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/open.dart';
import 'package:sqlite3/sqlite3.dart' as sql;
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'schema.dart';

void loadCipherLibrary() {
  if (Platform.isAndroid) {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }
  if (Platform.isLinux) {
    final path =
        Platform.environment['MIZON_SQLCIPHER_PATH'] ?? 'libsqlcipher.so';
    open.overrideFor(OperatingSystem.linux, () => DynamicLibrary.open(path));
  }
}

void configureCipher(sql.Database database, Uint8List key) {
  if (database.select('PRAGMA cipher_version').isEmpty) {
    throw StateError('SQLCipher is required. Plaintext storage is forbidden.');
  }
  if (key.length != 32) throw ArgumentError('Expected a 256-bit protected key');
  final hex = key.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  database.execute('PRAGMA key = "x\'$hex\'"');
  database.select(
    'SELECT count(*) FROM sqlite_master',
  ); // authenticates the key
  database.execute('PRAGMA foreign_keys=ON');
  database.execute('PRAGMA journal_mode=WAL');
  database.execute('PRAGMA synchronous=FULL');
  database.execute('PRAGMA secure_delete=ON');
  database.execute('PRAGMA temp_store=MEMORY');
  database.execute('PRAGMA busy_timeout=5000');
}

class MizonDatabase extends GeneratedDatabase {
  MizonDatabase(super.executor);
  static Future<MizonDatabase> encrypted(File file, Uint8List key) async {
    await file.parent.create(recursive: true);
    return MizonDatabase(
      NativeDatabase.createInBackground(
        file,
        isolateSetup: loadCipherLibrary,
        setup: (db) => configureCipher(db, key),
      ),
    );
  }

  @override
  int get schemaVersion => 6;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => transaction(() async {
      for (final version in schemaMigrations.keys) {
        for (final statement in schemaMigrations[version]!) {
          await customStatement(statement);
        }
      }
      await customStatement('PRAGMA user_version=$schemaVersion');
    }),
    onUpgrade: (m, from, to) async {
      if (from < 1 || from > to || to > schemaVersion) {
        throw StateError('Unsupported schema version');
      }
      await transaction(() async {
        for (var version = from + 1; version <= to; version++) {
          final statements = schemaMigrations[version];
          if (statements == null) {
            throw StateError('Missing migration $version');
          }
          for (final statement in statements) {
            await customStatement(statement);
          }
        }
        if ((await customSelect('PRAGMA foreign_key_check').get()).isNotEmpty) {
          throw StateError('Migration foreign key violation');
        }
        await customStatement('PRAGMA user_version=$to');
      });
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys=ON');
      if ((await customSelect('PRAGMA foreign_key_check').get()).isNotEmpty) {
        throw StateError('Database integrity check failed');
      }
    },
  );
  Future<List<Map<String, dynamic>>> rows(
    String query, [
    List<Object?> args = const [],
  ]) async {
    final result = await customSelect(
      query,
      variables: args.map(_variable).toList(),
    ).get();
    return result.map((r) => r.data).toList();
  }

  Variable _variable(Object? value) => switch (value) {
    int v => Variable<int>(v),
    String v => Variable<String>(v),
    double v => Variable<double>(v),
    _ => Variable<String>(value?.toString()),
  };
  Future<void> run(String query, [List<Object?> args = const []]) =>
      customStatement(query, args);
  static final safeName = RegExp(r'^[a-z][a-z0-9_]*$');
  Future<void> insert(
    String table,
    Map<String, Object?> values, {
    bool ignore = false,
  }) async {
    if (!safeName.hasMatch(table) ||
        values.keys.any((k) => !safeName.hasMatch(k))) {
      throw ArgumentError('Invalid SQL identifier');
    }
    final keys = values.keys.toList();
    await run(
      'INSERT ${ignore ? 'OR IGNORE ' : ''}INTO $table (${keys.join(',')}) VALUES (${List.filled(keys.length, '?').join(',')})',
      keys.map((k) => values[k]).toList(),
    );
  }

  Future<void> updateRow(
    String table,
    String id,
    String profile,
    Map<String, Object?> values,
  ) async {
    if (!safeName.hasMatch(table) ||
        values.keys.any((k) => !safeName.hasMatch(k))) {
      throw ArgumentError('Invalid SQL identifier');
    }
    await run(
      'UPDATE $table SET ${values.keys.map((k) => '$k=?').join(',')} WHERE id=? AND profile_id=?',
      [...values.values, id, profile],
    );
  }

  Future<void> integrity() async {
    final result = await rows('PRAGMA integrity_check');
    if (result.length != 1 || result.single.values.first != 'ok') {
      throw StateError('Integrity check failed');
    }
    if ((await rows('PRAGMA foreign_key_check')).isNotEmpty) {
      throw StateError('Foreign key violation');
    }
    final cacheErrors = await rows(
      "SELECT a.id FROM accounts a LEFT JOIN account_balances b ON b.account_id=a.id WHERE b.account_id IS NULL OR b.minor<>(SELECT coalesce(sum(e.minor),0) FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id WHERE e.account_id=a.id AND t.status='posted') OR b.book_minor<>(SELECT coalesce(sum(e.book_minor),0) FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id WHERE e.account_id=a.id AND t.status='posted')",
    );
    if (cacheErrors.isNotEmpty) {
      throw StateError('Account cache differs from ledger; rebuild required');
    }
    final allocationErrors = await rows(
      "SELECT p.transaction_id FROM transaction_participants p JOIN transactions t ON t.id=p.transaction_id GROUP BY p.transaction_id HAVING t.kind NOT IN ('expense','refund') OR sum(p.minor)<>coalesce(abs(json_extract(t.metadata_json,'\$.amountMinor')),-1) OR sum(p.book_minor)<>(SELECT coalesce(sum(e.book_minor),0) FROM ledger_entries e JOIN accounts a ON a.id=e.account_id WHERE e.transaction_id=p.transaction_id AND a.kind='expense')",
    );
    if (allocationErrors.isNotEmpty) {
      throw StateError('Member allocations differ from the ledger');
    }
    if ((await rows(
      "SELECT t.id FROM transactions t JOIN ledger_entries e ON e.transaction_id=t.id WHERE t.status='posted' GROUP BY t.id HAVING sum(e.book_minor)<>0 OR count(*)<2",
    )).isNotEmpty) {
      throw StateError('Ledger imbalance');
    }
  }
}
