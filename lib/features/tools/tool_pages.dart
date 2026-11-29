import 'dart:convert';
import 'dart:io';
import 'package:finance_core/finance_core.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../core/database/repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/file_service.dart';
import '../../core/theme/design_system.dart';
import '../../core/widgets/components.dart';

class ToolPage extends ConsumerStatefulWidget {
  final String section;
  const ToolPage({super.key, required this.section});
  @override
  ConsumerState<ToolPage> createState() => _ToolPageState();
}

class _ToolPageState extends ConsumerState<ToolPage> {
  bool busy = false;
  String reportType = 'cashflow', format = 'csv', reportFormat = 'pdf';
  String? walletId, categoryId;
  String? importName;
  List<List<String>> importRows = [];
  Map<String, int> columns = {};
  List<ImportRow> preview = [];
  bool duplicates = false, excludeInvalid = false;
  DateTimeRange range = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month),
    end: DateTime.now(),
  );
  MizonRepository get repo => ref.read(repositoryProvider);
  Future<void> action(Future<void> Function() callback) async {
    setState(() => busy = true);
    await runAction(context, callback, success: false);
    if (mounted) setState(() => busy = false);
  }

  Future<String?> password({bool create = false}) async {
    final fields = await recordForm(context, 'backup', [
      const FieldSpec(
        'password',
        'password',
        kind: 'password',
        hint: 'backupPassword',
      ),
      if (create) const FieldSpec('confirm', 'confirm', kind: 'password'),
    ]);
    if (fields == null) return null;
    final password = fields['password'] as String;
    if (create && (password.length < 10 || password != fields['confirm'])) {
      throw ArgumentError(
        'Passwords must match and contain at least 10 characters',
      );
    }
    return password;
  }

  Future<void> createBackup() async {
    final pass = await password(create: true);
    if (pass == null) return;
    if (!mounted) return;
    final grant = await authorizeDeviceData(context, repo);
    if (grant == null) return;
    final bytes = await BackupService(repo).create(pass, grant: grant);
    if (!mounted) return;
    final filename = 'MIZON-${isoDay(DateTime.now())}.mizon';
    final path = await LocalFileService.save(filename, bytes);
    if (path == null) return;
    await repo.db.insert('backup_history', {
      'id': newId(),
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'filename': filename,
      'size_bytes': bytes.length,
      'sha256': sha256.convert(bytes).toString(),
      'status': 'created',
    });
    repo.changed();
  }

  Future<void> restoreBackup() async {
    final picked = await LocalFileService.pick(['mizon']);
    if (picked == null) return;
    if (!mounted) return;
    final pass = await password();
    if (pass == null) return;
    final service = BackupService(repo),
        preview = await BackupService(repo).preview(picked.$2, pass);
    if (!mounted) return;
    final confirmed = await askConfirm(
      context,
      'restoreConfirm',
      detail:
          '${preview.createdAt}\n${context.tr('profiles')}: ${preview.profiles}\n${context.tr('transactions')}: ${preview.transactions}\n${context.tr('attachments')}: ${preview.attachments}',
    );
    if (!confirmed) return;
    if (!mounted) return;
    final grant = await authorizeDeviceData(context, repo);
    if (grant == null) return;
    await service.restore(preview, grant: grant);
    ref.read(lockedProvider.notifier).state =
        repo.profileId != null && await repo.security.hasPin(repo.scope);
    if (mounted) context.go(repo.profileId == null ? '/welcome' : '/');
  }

  Future<void> pickImport() async {
    final picked = await LocalFileService.pick(['csv', 'xlsx']);
    if (picked == null) return;
    var delimiter = ',';
    if (picked.$1.toLowerCase().endsWith('.csv')) {
      final first = utf8.decode(picked.$2).split('\n').first;
      if (';'.allMatches(first).length > ','.allMatches(first).length) {
        delimiter = ';';
      }
    }
    final rows = await LocalFileService(
      repo,
    ).readImport(picked.$1, picked.$2, delimiter: delimiter);
    if (rows.length < 2) {
      throw const FormatException(
        'Import requires a header and at least one row',
      );
    }
    importName = picked.$1;
    importRows = rows;
    preview = [];
    final headers = rows.first.map(normalizeText).toList();
    columns = {};
    const aliases = {
      'date': ['date', 'sana', 'data'],
      'title': ['title', 'name', 'nomi', 'nazvanie', 'opisanie'],
      'amount': ['amount', 'summa', 'sum'],
      'kind': ['kind', 'type', 'tur', 'tip'],
    };
    for (final key in aliases.keys) {
      final i = headers.indexWhere((h) => aliases[key]!.contains(h));
      if (i >= 0) columns[key] = i;
    }
  }

  Future<void> makePreview(List<DbRow> wallets) async {
    if (importRows.isEmpty || walletId == null) return;
    final native = await repo.currency(
      wallets.singleWhere((w) => w['id'] == walletId)['currency_code']
          as String,
    );
    final existing = await repo.transactions(walletId: walletId, limit: 100000);
    final fingerprints = {
      for (final tx in existing)
        '${tx['local_date']}|${tx['kind']}|${tx['currency_code']}|${tx['amount_minor']}|${(tx['title'] as String).trim().toLowerCase()}',
    };
    final rows = importRows.skip(1).map((row) => [...row]).toList();
    for (final row in rows) {
      final index = columns['kind'];
      if (index != null && index < row.length) {
        final value = normalizeText(row[index]);
        row[index] =
            ['daromad', 'kirim', 'doxod', 'income', 'credit'].contains(value)
            ? 'income'
            : [
                'xarajat',
                'chiqim',
                'rasxod',
                'expense',
                'debit',
              ].contains(value)
            ? 'expense'
            : value;
      }
    }
    preview = const ImportEngine().preview(
      rows,
      columns,
      native,
      existing: fingerprints,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(changesProvider);
    return PageLayout(
      title: widget.section,
      child: widget.section == 'backup'
          ? backup()
          : repo.profileId == null
          ? EmptyState(onAdd: () => context.go('/welcome'))
          : DataView(
              future: Future.wait([
                repo.wallets(),
                repo.categories(type: 'expense'),
              ]),
              builder: (data) {
                final wallets = data[0], categories = data[1];
                if (widget.section == 'import') {
                  walletId ??= wallets.firstOrNull?['id'] as String?;
                }
                if (widget.section == 'import') {
                  categoryId ??= categories.firstOrNull?['id'] as String?;
                }
                return widget.section == 'import'
                    ? importView(wallets, categories)
                    : exportView(wallets, categories);
              },
            ),
    );
  }

  Widget backup() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MIcon('backup', color: MizonColors.primary, size: 36),
            const SizedBox(height: 16),
            Text(
              context.tr('backup'),
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(context.tr('localOnly'), style: const TextStyle(height: 1.6)),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: busy ? null : () => action(createBackup),
              icon: const MIcon('backup', color: Colors.white, size: 20),
              label: Text(context.tr('createBackup')),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: busy ? null : () => action(restoreBackup),
              icon: const MIcon('history', size: 20),
              label: Text(context.tr('restoreBackup')),
            ),
            if (busy) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
      const SectionTitle('autoBackup'),
      Panel(
        child: DataView(
          future: repo
              .setting('auto_backup', scope: 'app')
              .then((s) => s == 'true'),
          builder: (enabled) => SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(context.tr('autoBackup')),
            subtitle: Text(context.tr('localOnly')),
            value: enabled,
            onChanged: busy
                ? null
                : (value) => action(() async {
                    if (value) {
                      final pass = await password(create: true);
                      if (pass == null) return;
                      if (!mounted) return;
                      final grant = await authorizeDeviceData(context, repo);
                      if (grant == null) return;
                      await repo.security.rememberAutomaticAccess(
                        await BackupService(repo).deviceProfileIds(),
                        grant,
                      );
                      await repo.security.storage.write(
                        key: 'auto_backup_password',
                        value: pass,
                      );
                    } else {
                      await repo.security.storage.delete(
                        key: 'auto_backup_password',
                      );
                      await repo.security.storage.delete(
                        key: 'auto_backup_authorization',
                      );
                    }
                    await repo.setSetting(
                      'auto_backup',
                      value.toString(),
                      scope: 'app',
                    );
                    if (value) await BackupService(repo).automaticBackup();
                  }),
          ),
        ),
      ),
      DataView(
        future: Future.wait([
          repo.setting('auto_backup', scope: 'app'),
          BackupService(repo).automaticAccessValid(),
        ]),
        builder: (state) => state[0] == 'true' && state[1] != true
            ? Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Panel(
                  child: Text(context.tr('autoBackupAuthorization')),
                ),
              )
            : const SizedBox.shrink(),
      ),
      const SectionTitle('history'),
      DataView(
        future: repo.db.rows(
          'SELECT * FROM backup_history ORDER BY created_at DESC LIMIT 30',
        ),
        builder: (rows) => Panel(
          child: Column(
            children: [
              if (rows.isEmpty) Text(context.tr('empty')),
              for (final row in rows)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const MIcon('file', size: 20),
                  title: Text(row['filename'] as String),
                  subtitle: Text(
                    '${number(row, 'size_bytes') ~/ 1024} KB · ${DateTime.fromMillisecondsSinceEpoch(number(row, 'created_at'))}',
                  ),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      DataView(
        future: Directory('${repo.directory.path}/backups').exists().then(
          (exists) async => exists
              ? await Directory(
                  '${repo.directory.path}/backups',
                ).list().where((f) => f.path.endsWith('.mizon')).toList()
              : <FileSystemEntity>[],
        ),
        builder: (files) => Column(
          children: [
            for (final file in files)
              ListTile(
                title: Text(file.uri.pathSegments.last),
                leading: const MIcon('backup'),
                onTap: () => action(() async {
                  await LocalFileService.save(
                    file.uri.pathSegments.last,
                    await File(file.path).readAsBytes(),
                  );
                }),
              ),
          ],
        ),
      ),
    ],
  );
  Widget exportView(List<DbRow> wallets, List<DbRow> categories) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(widget.section),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                final chosen = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2200),
                  initialDateRange: range,
                );
                if (chosen != null) setState(() => range = chosen);
              },
              icon: const MIcon('calendar', size: 18),
              label: Text('${isoDay(range.start)} — ${isoDay(range.end)}'),
            ),
            const SizedBox(height: 16),
            if (widget.section == 'reports')
              DropdownButtonFormField<String>(
                initialValue: reportType,
                decoration: InputDecoration(labelText: context.tr('reports')),
                items:
                    [
                          'cashflow',
                          'income',
                          'expense',
                          'wallets',
                          'budgets',
                          'debts',
                          'loans',
                          'savings',
                          'netWorth',
                        ]
                        .map(
                          (key) => DropdownMenuItem(
                            value: key,
                            child: Text(
                              context.tr(key == 'loans' ? 'credits' : key),
                            ),
                          ),
                        )
                        .toList(),
                onChanged: (v) => setState(() => reportType = v!),
              ),
            if (widget.section == 'reports') ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: reportFormat,
                decoration: InputDecoration(labelText: context.tr('file')),
                items: ['pdf', 'xlsx']
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text(value.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => reportFormat = value!),
              ),
            ],
            if (widget.section == 'export') ...[
              DropdownButtonFormField<String>(
                initialValue: format,
                decoration: InputDecoration(labelText: context.tr('file')),
                items: ['csv', 'xlsx']
                    .map(
                      (f) => DropdownMenuItem(
                        value: f,
                        child: Text(f.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => format = v!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: walletId ?? '',
                isExpanded: true,
                decoration: InputDecoration(labelText: context.tr('wallet')),
                items: [
                  DropdownMenuItem(value: '', child: Text(context.tr('all'))),
                  ...wallets.map(
                    (w) => DropdownMenuItem(
                      value: w['id'] as String,
                      child: Text(w['name'] as String),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => walletId = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: '',
                isExpanded: true,
                decoration: InputDecoration(labelText: context.tr('category')),
                items: [
                  DropdownMenuItem(value: '', child: Text(context.tr('all'))),
                  ...categories.map(
                    (w) => DropdownMenuItem(
                      value: w['id'] as String,
                      child: Text(context.categoryText(w['name'] as String)),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => categoryId = v),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: busy
                  ? null
                  : () => action(() async {
                      final service = LocalFileService(repo);
                      final bytes = widget.section == 'reports'
                          ? reportFormat == 'xlsx'
                                ? await service.reportWorkbook(
                                    range.start,
                                    range.end,
                                    type: reportType,
                                  )
                                : await service.report(
                                    range.start,
                                    range.end,
                                    type: reportType,
                                  )
                          : await service.exportTransactions(
                              format,
                              range.start,
                              range.end,
                              walletId: walletId?.isEmpty == true
                                  ? null
                                  : walletId,
                              categoryId: categoryId?.isEmpty == true
                                  ? null
                                  : categoryId,
                            );
                      final extension = widget.section == 'reports'
                          ? reportFormat
                          : format;
                      if (!mounted) return;
                      await LocalFileService.save(
                        'MIZON-${isoDay(range.start)}-${isoDay(range.end)}.$extension',
                        bytes,
                      );
                    }),
              icon: const MIcon('file', color: Colors.white, size: 20),
              label: Text(context.tr('export')),
            ),
            if (busy) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
      if (widget.section == 'reports') ...[
        const SectionTitle('preview'),
        DataView(
          future: repo.totals(range.start, range.end),
          builder: (totals) => Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder(
                  future: repo.baseCurrency(),
                  builder: (c, s) => !s.hasData
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.tr('income')),
                            const SizedBox(height: 8),
                            AmountText(number(totals, 'income'), s.data!),
                            const SizedBox(height: 16),
                            Text(context.tr('expense')),
                            const SizedBox(height: 8),
                            AmountText(number(totals, 'expense'), s.data!),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );
  Widget importView(List<DbRow> wallets, List<DbRow> categories) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'CSV / XLSX',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Text(context.tr('reviewRequired')),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: busy ? null : () => action(pickImport),
              icon: const MIcon('file', color: Colors.white, size: 20),
              label: Text(context.tr('file')),
            ),
            if (importName != null) ...[
              const SizedBox(height: 16),
              Text(
                importName!,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: walletId,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.tr('wallet')),
                items: wallets
                    .map(
                      (w) => DropdownMenuItem(
                        value: w['id'] as String,
                        child: Text('${w['name']} · ${w['currency_code']}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => walletId = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.tr('category')),
                items: categories
                    .map(
                      (w) => DropdownMenuItem(
                        value: w['id'] as String,
                        child: Text(context.categoryText(w['name'] as String)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => categoryId = v),
              ),
              const SizedBox(height: 18),
              for (final key in ['date', 'title', 'amount', 'kind'])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('$importName$key'),
                    initialValue: columns[key],
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: context.tr(
                        key == 'title'
                            ? 'name'
                            : key == 'kind'
                            ? 'transactions'
                            : key,
                      ),
                    ),
                    items: List.generate(
                      importRows.first.length,
                      (i) => DropdownMenuItem(
                        value: i,
                        child: Text(
                          '${i + 1}: ${importRows.first[i]}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    onChanged: (v) => setState(() => columns[key] = v!),
                  ),
                ),
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () => action(() => makePreview(wallets)),
                child: Text(context.tr('preview')),
              ),
            ],
            if (busy) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
      if (preview.isNotEmpty) ...[
        const SectionTitle('preview'),
        Panel(
          child: Column(
            children: [
              Text(
                '${preview.length} · ${context.tr('invalid')}: ${preview.where((r) => !r.valid).length} · ${context.tr('duplicate')}: ${preview.where((r) => r.duplicate).length}',
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('duplicate')),
                value: duplicates,
                onChanged: (v) => setState(() => duplicates = v),
              ),
              if (preview.any((r) => !r.valid))
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${context.tr('delete')}: ${context.tr('invalid')}',
                  ),
                  value: excludeInvalid,
                  onChanged: (v) => setState(() => excludeInvalid = v),
                ),
              SizedBox(
                height: 320,
                child: ListView.builder(
                  itemCount: preview.length,
                  itemBuilder: (c, i) {
                    final row = preview[i];
                    return ListTile(
                      leading: MIcon(
                        row.valid ? 'check' : 'close',
                        color: row.valid
                            ? MizonColors.income
                            : MizonColors.expense,
                        size: 20,
                      ),
                      title: Text('#${row.line} ${row.title}'),
                      subtitle: Text(
                        row.errors.isEmpty
                            ? '${row.amount?.format()} · ${row.date == null ? '' : isoDay(row.date!)}${row.duplicate ? ' · ${context.tr('duplicate')}' : ''}'
                            : row.errors.join(', '),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed:
                    busy ||
                        walletId == null ||
                        categoryId == null ||
                        (!excludeInvalid && preview.any((r) => !r.valid))
                    ? null
                    : () => action(() async {
                        if (!await askConfirm(context, 'confirm')) return;
                        await LocalFileService(repo).commitImport(
                          importName!,
                          excludeInvalid
                              ? preview.where((r) => r.valid).toList()
                              : preview,
                          walletId!,
                          categoryId!,
                          includeDuplicates: duplicates,
                        );
                        preview = [];
                        importRows = [];
                        importName = null;
                      }),
                child: Text(context.tr('confirm')),
              ),
            ],
          ),
        ),
      ],
      const SectionTitle('history'),
      DataView(
        future: repo.records('import_batches', orderBy: 'imported_at DESC'),
        builder: (batches) => Column(
          children: [
            if (batches.isEmpty) Panel(child: Text(context.tr('empty'))),
            for (final batch in batches)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Panel(
                  child: ListTile(
                    title: Text(batch['filename'] as String),
                    subtitle: Text(
                      '${batch['row_count']} · ${batch['undone'] == 1 ? context.tr('cancelled') : context.tr('saved')}',
                    ),
                    trailing: batch['undone'] == 1
                        ? null
                        : IconButton(
                            tooltip: context.tr('importUndo'),
                            icon: const MIcon('history'),
                            onPressed: () => action(() async {
                              if (await askConfirm(context, 'importUndo')) {
                                await LocalFileService(
                                  repo,
                                ).undoImport(batch['id'] as String);
                              }
                            }),
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
