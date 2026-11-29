import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import '../database/repository.dart';
import '../database/schema.dart';
import '../security/security_service.dart';

class BackupPreview {
  final String createdAt;
  final int schemaVersion, profiles, transactions, attachments;
  final Map<String, dynamic> payload;
  const BackupPreview(
    this.createdAt,
    this.schemaVersion,
    this.profiles,
    this.transactions,
    this.attachments,
    this.payload,
  );
}

class BackupService {
  final MizonRepository repository;
  BackupService(this.repository);
  static const maxSize = 300 * 1024 * 1024;
  Future<List<String>> deviceProfileIds() async => (await repository.db.rows(
    'SELECT id FROM profiles ORDER BY id',
  )).map((p) => p['id'] as String).toList();
  Future<bool> automaticAccessValid() async =>
      repository.security.automaticDeviceAccessValid(await deviceProfileIds());
  Future<Uint8List> create(
    String password, {
    DeviceDataGrant? grant,
    bool automatic = false,
  }) async {
    await repository.security.requireDeviceDataAccess(
      await deviceProfileIds(),
      grant,
      automatic: automatic,
    );
    final payload = <String, dynamic>{
      'format': 1,
      'schema': repository.db.schemaVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    final tables = <String, List<DbRow>>{};
    await repository.db.transaction(() async {
      final names = await repository.db.rows(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
      );
      for (final row in names) {
        final name = row['name'] as String;
        if (!RegExp(r'^[a-z_]+$').hasMatch(name)) {
          throw StateError('Unexpected schema');
        }
        tables[name] = await repository.db.rows('SELECT * FROM $name');
      }
    });
    final snapshotIds = (tables['profiles'] ?? [])
        .map((p) => p['id'] as String)
        .toList();
    await repository.security.requireDeviceDataAccess(
      snapshotIds,
      grant,
      automatic: automatic,
    );
    payload['tables'] = tables;
    final attachmentKey = await repository.security.masterKey();
    payload['attachmentKey'] = base64Encode(attachmentKey);
    final archive = Archive();
    final manifest = <String, String>{};
    final data = utf8.encode(jsonEncode(payload));
    archive.addFile(ArchiveFile('data.json', data.length, data));
    manifest['data.json'] = sha256.convert(data).toString();
    var total = data.length;
    if (total > maxSize) throw StateError('Backup exceeds 300 MB');
    for (final row in tables['attachments'] ?? <DbRow>[]) {
      final id = row['id'] as String;
      if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) {
        throw StateError('Invalid attachment id');
      }
      final relative = row['path'] as String;
      if (!relative.startsWith('attachments/') ||
          relative.contains('..') ||
          relative.contains('\\')) {
        throw StateError('Invalid attachment path');
      }
      final file = File('${repository.directory.path}/$relative');
      if (total + await file.length() > maxSize) {
        throw StateError('Backup exceeds 300 MB');
      }
      final bytes = await file.readAsBytes();
      final clear = await repository.security.unseal(
        bytes,
        attachmentKey,
        context: id,
      );
      if (clear.length != row['size_bytes'] ||
          sha256.convert(clear).toString() != row['sha256']) {
        throw StateError('Attachment integrity failure');
      }
      total += bytes.length;
      if (total > maxSize) throw StateError('Backup exceeds 300 MB');
      final name = 'attachments/$id.sec';
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
      manifest[name] = sha256.convert(bytes).toString();
    }
    final metadata = utf8.encode(jsonEncode(manifest));
    archive.addFile(ArchiveFile('manifest.json', metadata.length, metadata));
    final zipped = ZipEncoder().encode(archive)!;
    if (zipped.length > maxSize) throw StateError('Backup exceeds 300 MB');
    await repository.security.requireDeviceDataAccess(
      snapshotIds,
      grant,
      automatic: automatic,
    );
    return repository.security.encryptPassword(zipped, password);
  }

  Future<BackupPreview> preview(Uint8List bytes, String password) async {
    final decrypted = await repository.security.decryptPassword(
      bytes,
      password,
    );
    // Inspect central directory sizes before inflating (zip-bomb defence).
    final directory = ZipDirectory.read(InputStream(decrypted));
    var expanded = 0;
    for (final entry in directory.fileHeaders) {
      expanded += entry.uncompressedSize ?? (maxSize + 1);
      if (expanded > maxSize ||
          entry.filename.startsWith('/') ||
          entry.filename.contains('..') ||
          entry.filename.contains('\\')) {
        throw const FormatException('Unsafe backup archive');
      }
    }
    if (directory.fileHeaders.length > 20000) {
      throw const FormatException('Too many backup files');
    }
    final archive = ZipDecoder().decodeBytes(decrypted, verify: true);
    final files = {for (final f in archive.files) f.name: f};
    if (files.length != archive.files.length ||
        !files.containsKey('data.json') ||
        !files.containsKey('manifest.json')) {
      throw const FormatException('Invalid backup structure');
    }
    final manifest =
        jsonDecode(utf8.decode(files['manifest.json']!.content as List<int>))
            as Map<String, dynamic>;
    if (manifest.length + 1 != files.length) {
      throw const FormatException('Unexpected backup entries');
    }
    for (final entry in manifest.entries) {
      final file = files[entry.key];
      if (file == null ||
          sha256.convert(file.content as List<int>).toString() != entry.value) {
        throw const FormatException('Backup integrity failure');
      }
    }
    final payload =
        jsonDecode(utf8.decode(files['data.json']!.content as List<int>))
            as Map<String, dynamic>;
    if (payload['format'] != 1 ||
        payload['schema'] is! int ||
        payload['schema'] < 1 ||
        payload['schema'] > repository.db.schemaVersion) {
      throw const FormatException('Unsupported backup version');
    }
    final tables = (payload['tables'] as Map).cast<String, dynamic>();
    if (tables['profiles'] is! List || tables['transactions'] is! List) {
      throw const FormatException('Incomplete backup');
    }
    if ((tables['transactions'] as List).length > 1000000) {
      throw const FormatException('Backup transaction limit exceeded');
    }
    payload['_attachmentFiles'] = {
      for (final entry in files.entries.where(
        (e) => e.key.startsWith('attachments/'),
      ))
        entry.key: Uint8List.fromList(entry.value.content as List<int>),
    };
    return BackupPreview(
      payload['createdAt'] as String,
      payload['schema'] as int,
      (tables['profiles'] as List).length,
      (tables['transactions'] as List).length,
      (tables['attachments'] as List? ?? []).length,
      payload,
    );
  }

  Future<void> restore(BackupPreview preview, {DeviceDataGrant? grant}) async {
    await repository.security.requireDeviceDataAccess(
      await deviceProfileIds(),
      grant,
    );
    final db = repository.db;
    final payload = preview.payload;
    final source = (payload['tables'] as Map).cast<String, dynamic>();
    final tableNames = (await db.rows(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
    )).map((r) => r['name'] as String).toSet();
    if (source.keys.any((name) => !tableNames.contains(name))) {
      throw const FormatException('Unexpected backup tables');
    }
    final oldKey = base64Decode(payload['attachmentKey'] as String),
        newKey = await repository.security.masterKey();
    if (oldKey.length != 32) {
      throw const FormatException('Invalid attachment key');
    }
    final stage = Directory(
      '${repository.directory.path}/attachments/restore-${newId()}',
    );
    await stage.create(recursive: true);
    final records = <String, List<DbRow>>{};
    for (final entry in source.entries) {
      records[entry.key] = (entry.value as List)
          .map((r) => Map<String, dynamic>.from(r as Map))
          .toList();
    }
    try {
      final files = payload['_attachmentFiles'] as Map<String, Uint8List>;
      for (final row in records['attachments'] ?? <DbRow>[]) {
        final id = row['id'] as String;
        if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) {
          throw const FormatException('Invalid attachment');
        }
        final sealed = files['attachments/$id.sec'];
        if (sealed == null) throw const FormatException('Attachment missing');
        final clear = await repository.security.unseal(
          sealed,
          oldKey,
          context: id,
        );
        if (sha256.convert(clear).toString() != row['sha256']) {
          throw const FormatException('Attachment checksum failure');
        }
        final target = File('${stage.path}/$id.sec');
        await target.writeAsBytes(
          await repository.security.seal(clear, newKey, context: id),
          flush: true,
        );
        row['path'] =
            'attachments/${stage.uri.pathSegments.where((s) => s.isNotEmpty).last}/$id.sec';
      }
      // DDL, records, settings and journal validation are one SQLite transaction.
      // Attachment paths switch with the same commit; staged files are immutable.
      await db.run('PRAGMA foreign_keys=OFF');
      try {
        await db.transaction(() async {
          final triggers = await db.rows(
            "SELECT name FROM sqlite_master WHERE type='trigger'",
          );
          for (final trigger in triggers) {
            await db.run('DROP TRIGGER ${trigger['name']}');
          }
          for (final table in tableNames) {
            await db.run('DROP TABLE $table');
          }
          for (final version in schemaMigrations.keys) {
            for (final statement in schemaMigrations[version]!) {
              await db.run(statement);
            }
          }
          final statuses = <String, String>{};
          for (final entry in records.entries) {
            if ([
              'account_balances',
              'daily_summaries',
              'monthly_summaries',
            ].contains(entry.key)) {
              continue;
            }
            final fields = (await db.rows(
              'PRAGMA table_info(${entry.key})',
            )).map((r) => r['name'] as String).toSet();
            for (final row in entry.value) {
              if (row.keys.any((k) => !fields.contains(k))) {
                throw const FormatException('Unknown backup column');
              }
              if (entry.key == 'transactions') {
                statuses[row['id'] as String] = row['status'] as String;
                row['status'] = 'draft';
              }
              await db.insert(entry.key, row);
            }
          }
          for (final status in statuses.entries) {
            if (status.value != 'draft') {
              // Validate every financial record, including cancelled revisions.
              await db.run(
                "UPDATE transactions SET status='posted' WHERE id=?",
                [status.key],
              );
              if (status.value != 'posted') {
                await db.run('UPDATE transactions SET status=? WHERE id=?', [
                  status.value,
                  status.key,
                ]);
              }
            }
          }
          await db.run(
            "INSERT INTO daily_summaries(profile_id,local_date,income_minor,expense_minor) SELECT t.profile_id,t.local_date,coalesce(sum(CASE WHEN a.kind='income' THEN -e.book_minor ELSE 0 END),0),coalesce(sum(CASE WHEN a.kind='expense' THEN e.book_minor ELSE 0 END),0) FROM transactions t JOIN ledger_entries e ON e.transaction_id=t.id JOIN accounts a ON a.id=e.account_id WHERE t.status='posted' GROUP BY t.profile_id,t.local_date",
          );
          await db.run(
            "INSERT INTO monthly_summaries(profile_id,month,income_minor,expense_minor) SELECT profile_id,substr(local_date,1,7),sum(income_minor),sum(expense_minor) FROM daily_summaries GROUP BY profile_id,substr(local_date,1,7)",
          );
          await db.integrity();
        });
      } finally {
        await db.run('PRAGMA foreign_keys=ON');
      }
      await repository.initialize();
      repository.changed();
    } catch (_) {
      if (await stage.exists()) await stage.delete(recursive: true);
      rethrow;
    }
  }

  Future<void> automaticBackup() async {
    if (await repository.setting('auto_backup', scope: 'app') != 'true') return;
    final last = await repository.setting('last_backup', scope: 'app');
    if (last != null &&
        DateTime.now().difference(DateTime.parse(last)).inHours < 24) {
      return;
    }
    final password = await repository.security.storage.read(
      key: 'auto_backup_password',
    );
    if (password == null) return;
    final bytes = await create(password, automatic: true),
        folder = Directory('${repository.directory.path}/backups');
    await folder.create(recursive: true);
    final file = File(
      '${folder.path}/mizon-${DateTime.now().millisecondsSinceEpoch}.mizon',
    );
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsBytes(bytes, flush: true);
    await temporary.rename(file.path);
    await repository.db.insert('backup_history', {
      'id': newId(),
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'filename': file.uri.pathSegments.last,
      'size_bytes': bytes.length,
      'sha256': sha256.convert(bytes).toString(),
      'status': 'created',
    });
    await repository.setSetting(
      'last_backup',
      DateTime.now().toIso8601String(),
      scope: 'app',
    );
    final old =
        (await folder.list().where((f) => f.path.endsWith('.mizon')).toList())
          ..sort((a, b) => b.path.compareTo(a.path));
    for (final extra in old.skip(7)) {
      await extra.delete();
    }
  }
}
