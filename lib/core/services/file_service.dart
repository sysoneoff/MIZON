import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as image;
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:zxing2/qrcode.dart';
import '../database/repository.dart';

Uint8List _optimizeImage(Uint8List bytes) {
  final decoder = image.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (info == null || info.width * info.height > 40000000) {
    throw const FormatException('Unsafe image dimensions');
  }
  final decoded = decoder!.decodeFrame(0);
  if (decoded == null) throw const FormatException('Unsupported image');
  if (decoded.width * decoded.height > 40000000) {
    throw const FormatException('Image dimensions are too large');
  }
  final oriented = image.bakeOrientation(decoded);
  final scaled = oriented.width > 2048 || oriented.height > 2048
      ? image.copyResize(
          oriented,
          width: oriented.width >= oriented.height ? 2048 : null,
          height: oriented.height > oriented.width ? 2048 : null,
        )
      : oriented;
  return Uint8List.fromList(image.encodeJpg(scaled, quality: 82));
}

class LocalFileService {
  final MizonRepository repository;
  LocalFileService(this.repository);
  static Future<(String, Uint8List)?> pick(List<String> extensions) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions,
      withData: true,
    );
    if (result == null) return null;
    final file = result.files.single;
    if (file.size > 300 * 1024 * 1024) {
      throw const FormatException('File exceeds 300 MB');
    }
    final bytes =
        file.bytes ??
        (file.path == null ? null : await File(file.path!).readAsBytes());
    if (bytes == null) {
      throw const FormatException('Cannot read the selected file');
    }
    await _clearPickerCache();
    return (file.name, bytes);
  }

  static Future<void> _clearPickerCache() async {
    try {
      await FilePicker.platform.clearTemporaryFiles();
    } on UnsupportedError {
      /* Some desktop providers do not make a cache. */
    } on MissingPluginException {
      /* Host verification. */
    }
  }

  static Future<String?> save(String name, Uint8List bytes) async {
    final result = await FilePicker.platform.saveFile(
      dialogTitle: 'MIZON',
      fileName: name,
      type: FileType.custom,
      allowedExtensions: [name.split('.').last],
      bytes: bytes,
    );
    await _clearPickerCache();
    return result;
  }

  Future<void> attach(String transactionId, {bool camera = false}) async {
    String name;
    Uint8List bytes;
    if (camera) {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
      if (picked == null) return;
      name = picked.name;
      bytes = await picked.readAsBytes();
      // Camera plugin's transient plaintext is removed after sealing below.
      try {
        await _storeAttachment(transactionId, name, bytes);
      } finally {
        try {
          await File(picked.path).delete();
        } on FileSystemException {
          /* OS may have cleaned it */
        }
      }
      return;
    }
    final picked = await pick(['jpg', 'jpeg', 'png', 'webp', 'pdf']);
    if (picked == null) return;
    name = picked.$1;
    bytes = picked.$2;
    await _storeAttachment(transactionId, name, bytes);
  }

  Future<void> _storeAttachment(String tx, String name, Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > 20 * 1024 * 1024) {
      throw const FormatException('Attachment limit: 20 MB');
    }
    final exists = await repository.db.rows(
      'SELECT id FROM transactions WHERE id=? AND profile_id=?',
      [tx, repository.scope],
    );
    if (exists.isEmpty) {
      throw ArgumentError('Transaction outside active profile');
    }
    final isPdf =
        bytes.length > 5 &&
        ascii.decode(bytes.take(5).toList(), allowInvalid: true) == '%PDF-';
    var mime = 'application/pdf';
    if (!isPdf) {
      bytes = await compute(_optimizeImage, bytes);
      mime = 'image/jpeg';
    }
    final id = newId(),
        folder = Directory('${repository.directory.path}/attachments');
    await folder.create(recursive: true);
    final path = 'attachments/$id.sec';
    final sealed = await repository.security.seal(
      bytes,
      await repository.security.masterKey(),
      context: id,
    );
    final file = File('${repository.directory.path}/$path');
    await file.writeAsBytes(sealed, flush: true);
    try {
      await repository.addRecord('attachments', {
        'transaction_id': tx,
        'filename': name,
        'mime': mime,
        'path': path,
        'size_bytes': bytes.length,
        'sha256': sha256.convert(bytes).toString(),
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'id': id,
      });
    } catch (_) {
      await file.delete();
      rethrow;
    }
  }

  Future<Uint8List> attachment(DbRow row) async {
    if (row['profile_id'] != repository.scope) {
      throw ArgumentError('Profile isolation violation');
    }
    final path = row['path'] as String;
    if (!RegExp(
      r'^attachments/(?:restore-[A-Za-z0-9_-]+/)?[A-Za-z0-9_-]+\.sec$',
    ).hasMatch(path)) {
      throw const FormatException('Invalid attachment path');
    }
    final bytes = await File(
      '${repository.directory.path}/$path',
    ).readAsBytes();
    final clear = await repository.security.unseal(
      bytes,
      await repository.security.masterKey(),
      context: row['id'] as String,
    );
    if (sha256.convert(clear).toString() != row['sha256']) {
      throw const FormatException('Attachment checksum mismatch');
    }
    return clear;
  }

  Future<void> removeAttachment(DbRow row) async {
    if (row['profile_id'] != repository.scope) {
      throw ArgumentError('Profile isolation violation');
    }
    final path = row['path'] as String;
    if (!RegExp(
      r'^attachments/(?:restore-[A-Za-z0-9_-]+/)?[A-Za-z0-9_-]+\.sec$',
    ).hasMatch(path)) {
      throw const FormatException('Invalid attachment path');
    }
    await repository.db.run(
      'DELETE FROM attachments WHERE id=? AND profile_id=?',
      [row['id'], repository.scope],
    );
    final file = File('${repository.directory.path}/$path');
    if (await file.exists()) await file.delete();
    repository.changed();
  }

  Future<String> decodeQr(Uint8List bytes) async {
    final decoder = image.findDecoderForData(bytes);
    final info = decoder?.startDecode(bytes);
    if (info == null || info.width * info.height > 40000000) {
      throw const FormatException('Unsafe image dimensions');
    }
    final decoded = decoder!.decodeFrame(0);
    if (decoded == null) throw const FormatException('Image required');
    final pixels = Int32List(decoded.width * decoded.height);
    for (var y = 0; y < decoded.height; y++) {
      for (var x = 0; x < decoded.width; x++) {
        final pixel = decoded.getPixel(x, y);
        pixels[y * decoded.width + x] =
            (255 << 24) |
            (pixel.r.toInt() << 16) |
            (pixel.g.toInt() << 8) |
            pixel.b.toInt();
      }
    }
    return QRCodeReader()
        .decode(
          BinaryBitmap(
            HybridBinarizer(
              RGBLuminanceSource(decoded.width, decoded.height, pixels),
            ),
          ),
        )
        .text;
  }

  void _safeWorkbook(Uint8List bytes) {
    if (bytes.length > 20 * 1024 * 1024) {
      throw const FormatException('Import limit: 20 MB');
    }
    final zip = ZipDirectory.read(InputStream(bytes));
    var total = 0;
    for (final f in zip.fileHeaders) {
      total += f.uncompressedSize ?? (101 * 1024 * 1024);
      if (total > 100 * 1024 * 1024 ||
          f.filename.contains('..') ||
          f.filename.toLowerCase().contains('vbaproject')) {
        throw const FormatException('Unsafe XLSX file');
      }
    }
    if (zip.fileHeaders.length > 500) {
      throw const FormatException('Too many workbook entries');
    }
  }

  Future<List<List<String>>> readImport(
    String name,
    Uint8List bytes, {
    String delimiter = ',',
  }) async {
    if (bytes.length > 20 * 1024 * 1024) {
      throw const FormatException('Import limit: 20 MB');
    }
    if (name.toLowerCase().endsWith('.csv')) {
      return const CsvCodec().decode(utf8.decode(bytes), delimiter: delimiter);
    }
    if (!name.toLowerCase().endsWith('.xlsx')) {
      throw const FormatException('CSV or XLSX required');
    }
    _safeWorkbook(bytes);
    final workbook = Excel.decodeBytes(bytes);
    if (workbook.tables.isEmpty) throw const FormatException('Empty workbook');
    final rows = workbook.tables.values.first.rows;
    if (rows.length > 100001 || rows.any((r) => r.length > 100)) {
      throw const FormatException('Workbook exceeds import limits');
    }
    return rows
        .map(
          (row) => row
              .map(
                (cell) => switch (cell?.value) {
                  DateCellValue d => isoDay(d.asDateTimeLocal()),
                  DateTimeCellValue d => isoDay(d.asDateTimeLocal()),
                  FormulaCellValue _ => throw const FormatException(
                    'Formula cells are not imported',
                  ),
                  final value => value?.toString() ?? '',
                },
              )
              .toList(),
        )
        .toList();
  }

  Future<String> commitImport(
    String filename,
    List<ImportRow> rows,
    String walletId,
    String categoryId, {
    bool includeDuplicates = false,
  }) async {
    if (rows.any((r) => !r.valid)) {
      throw ArgumentError('Resolve every import error before confirmation');
    }
    final batch = newId(),
        eligible = rows
            .where((r) => includeDuplicates || !r.duplicate)
            .toList();
    await repository.atomic(() async {
      await repository.db.insert('import_batches', {
        'id': batch,
        'profile_id': repository.scope,
        'filename': filename,
        'imported_at': DateTime.now().millisecondsSinceEpoch,
        'row_count': eligible.length,
      });
      for (final row in eligible) {
        final cat = row.kind == 'income'
            ? await repository.categoryId('salary', type: 'income')
            : categoryId;
        final wallet = (await repository.wallets()).singleWhere(
          (w) => w['id'] == walletId,
        );
        if (wallet['currency_code'] != row.amount!.currency.code) {
          throw ArgumentError('Import currency must match the wallet');
        }
        await repository.saveTransaction(
          TransactionInput(
            kind: row.kind,
            title: row.title,
            walletId: walletId,
            categoryId: cat,
            amountMinor: row.amount!.minor,
            date: row.date!,
            importBatchId: batch,
          ),
          allowDuplicate: true,
        );
      }
      await repository.refreshAchievements();
    });
    repository.changed();
    return batch;
  }

  Future<void> undoImport(String id) async {
    await repository.db.transaction(() async {
      final transactions = await repository.db.rows(
        "SELECT id FROM transactions WHERE import_batch_id=? AND profile_id=? AND status='posted'",
        [id, repository.scope],
      );
      await repository.setTransactionStatus(
        transactions.map((t) => t['id'] as String).toList(),
        restore: false,
      );
      await repository.db.updateRow('import_batches', id, repository.scope, {
        'undone': 1,
      });
    });
    repository.changed();
  }

  Future<Uint8List> exportTransactions(
    String format,
    DateTime from,
    DateTime to, {
    String? walletId,
    String? categoryId,
  }) async {
    final rows = <List<String>>[
      ['date', 'title', 'kind', 'amount', 'currency', 'category', 'note'],
    ];
    await for (final tx in repository.iterateTransactions(
      from: from,
      to: to,
      walletId: walletId,
      categoryId: categoryId,
    )) {
      final currency = Currency(
        tx['currency_code'] as String,
        tx['currency_decimals'] as int? ?? 2,
      );
      rows.add([
        tx['local_date'] as String,
        tx['title'] as String,
        tx['kind'] as String,
        Money(number(tx, 'amount_minor'), currency).decimal,
        currency.code,
        tx['category_name'] as String? ?? '',
        tx['note'] as String,
      ]);
    }
    if (format == 'csv') {
      return Uint8List.fromList(
        utf8.encode('\uFEFF${const CsvCodec().encode(rows)}'),
      );
    }
    if (format == 'xlsx') {
      final workbook = Excel.createExcel();
      final sheet = workbook['MIZON'];
      workbook.delete('Sheet1');
      for (final row in rows) {
        sheet.appendRow(row.map((v) => TextCellValue(v)).toList());
      }
      for (var i = 0; i < rows.first.length; i++) {
        sheet.setColumnWidth(i, i == 1 ? 32 : 20);
      }
      return Uint8List.fromList(workbook.encode()!);
    }
    throw ArgumentError('Unknown export format');
  }

  Future<DbRow> reportData(
    DateTime from,
    DateTime to, {
    String type = 'cashflow',
  }) async {
    if (civil(to).isBefore(civil(from))) {
      throw ArgumentError('Invalid report period');
    }
    final base = await repository.baseCurrency(),
        totals = await repository.totals(from, to);
    final rows = <List<String>>[];
    var headers = <String>['Date', 'Transaction', 'Amount'];
    int? netWorth;
    Future<int> balanceAt(String account) async => number(
      (await repository.db.rows(
        "SELECT coalesce(sum(e.minor),0) amount FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id WHERE e.profile_id=? AND e.account_id=? AND t.status='posted' AND t.local_date<=?",
        [repository.scope, account, isoDay(to)],
      )).single,
      'amount',
    );
    switch (type) {
      case 'wallets':
        headers = ['Wallet', 'Balance at period end', 'Currency'];
        for (final wallet in await repository.wallets(archived: true)) {
          final currency = await repository.currency(
            wallet['currency_code'] as String,
          );
          rows.add([
            wallet['name'] as String,
            Money(
              await balanceAt(wallet['account_id'] as String),
              currency,
            ).decimal,
            currency.code,
          ]);
        }
      case 'debts':
      case 'loans':
        headers = [
          'Name / direction',
          'Original principal',
          'Remaining at period end',
          'Due date',
        ];
        for (final item in await repository.records(type)) {
          final account = await repository.account(
            item['account_id'] as String,
          );
          final direction = type == 'loans' || item['direction'] == 'borrow'
              ? -1
              : 1;
          rows.add([
            '${item['name']}${type == 'debts' ? ' · ${item['direction']}' : ''}',
            Money(number(item, 'principal_minor'), account.currency).format(),
            Money(
              (await balanceAt(account.id)) * direction,
              account.currency,
            ).format(),
            item['due_date'] as String? ?? item['first_due'] as String? ?? '',
          ]);
        }
      case 'savings':
        headers = ['Goal', 'Target', 'Saved at period end', 'Deadline'];
        for (final goal in await repository.records('savings_goals')) {
          final wallet = (await repository.db.rows(
            'SELECT account_id,currency_code FROM wallets WHERE id=? AND profile_id=?',
            [goal['wallet_id'], repository.scope],
          )).single;
          final currency = await repository.currency(
            wallet['currency_code'] as String,
          );
          rows.add([
            goal['name'] as String,
            Money(number(goal, 'target_minor'), base).format(),
            Money(
              await balanceAt(wallet['account_id'] as String),
              currency,
            ).format(),
            goal['due_date'] as String,
          ]);
        }
      case 'budgets':
        headers = [
          'Budget / period',
          'Limit including rollover',
          'Eligible expenses',
          'Remaining',
        ];
        for (final budget in await repository.records('budgets')) {
          final snapshots = await repository.db.rows(
            'SELECT * FROM budget_periods WHERE budget_id=? AND profile_id=? AND end_date>=? AND start_date<=? AND start_date<>? ORDER BY start_date',
            [
              budget['id'],
              repository.scope,
              isoDay(from),
              isoDay(to),
              budget['start_date'],
            ],
          );
          for (final period in snapshots) {
            rows.add([
              '${budget['name']} · ${period['start_date']} — ${period['end_date']}',
              Money(number(period, 'limit_minor'), base).format(),
              Money(number(period, 'spent_minor'), base).format(),
              Money(
                number(period, 'limit_minor') - number(period, 'spent_minor'),
                base,
              ).format(),
            ]);
          }
          if ((budget['start_date'] as String).compareTo(isoDay(to)) <= 0 &&
              (budget['end_date'] as String).compareTo(isoDay(from)) >= 0) {
            final status = await repository.budgetStatus(budget, today: to);
            rows.add([
              '${budget['name']} · ${budget['start_date']} — ${budget['end_date']}',
              Money(status.limit, base).format(),
              Money(status.spent, base).format(),
              Money(status.remaining, base).format(),
            ]);
          }
        }
      case 'netWorth':
        headers = [
          'Account / type',
          'Native balance',
          'Local rate value at period end',
        ];
        netWorth = 0;
        for (final item in await repository.db.rows(
          "SELECT * FROM accounts WHERE profile_id=? AND kind IN ('asset','liability') ORDER BY kind,name",
          [repository.scope],
        )) {
          final balance = await balanceAt(item['id'] as String);
          if (balance == 0) continue;
          final native = await repository.currency(
            item['currency_code'] as String,
          );
          final book = Money(balance, native)
              .convert(
                base,
                await repository.exchange(native.code, base.code, to),
              )
              .minor;
          netWorth = bounded(netWorth! + book);
          rows.add([
            '${item['name']} · ${item['kind']}',
            Money(balance, native).format(),
            Money(book, base).format(),
          ]);
        }
        rows.add(['Net worth', '', Money(netWorth ?? 0, base).format()]);
      case 'cashflow':
      case 'income':
      case 'expense':
        await for (final tx in repository.iterateTransactions(
          from: from,
          to: to,
        )) {
          // Refunds remain visible in an expense report; principal and transfers never enter the totals.
          if (type == 'income' && tx['kind'] != 'income') continue;
          if (type == 'expense' &&
              !['expense', 'refund'].contains(tx['kind'])) {
            continue;
          }
          rows.add([
            tx['local_date'] as String,
            '${tx['title']} · ${tx['kind']}',
            Money(
              number(tx, 'amount_minor'),
              Currency(
                tx['currency_code'] as String,
                tx['currency_decimals'] as int? ?? 2,
              ),
            ).format(),
          ]);
        }
      default:
        throw ArgumentError('Unknown report type');
    }
    return {
      'headers': headers,
      'rows': rows,
      'totals': totals,
      'base': base,
      'netWorth': netWorth,
    };
  }

  Future<Uint8List> reportWorkbook(
    DateTime from,
    DateTime to, {
    String type = 'cashflow',
  }) async {
    final data = await reportData(from, to, type: type),
        profile = await repository.profile();
    final workbook = Excel.createExcel(), sheet = workbook['MIZON report'];
    workbook.delete('Sheet1');
    for (final row in <List<String>>[
      ['MIZON', type, profile['name'] as String],
      ['From', isoDay(from), 'To', isoDay(to)],
      [
        'Income',
        Money(
          number(data['totals'] as DbRow, 'income'),
          data['base'] as Currency,
        ).format(),
      ],
      [
        'Expense',
        Money(
          number(data['totals'] as DbRow, 'expense'),
          data['base'] as Currency,
        ).format(),
      ],
      [],
      (data['headers'] as List).cast<String>(),
      ...(data['rows'] as List).cast<List<String>>(),
    ]) {
      sheet.appendRow(row.map((cell) => TextCellValue(cell)).toList());
    }
    for (var i = 0; i < (data['headers'] as List).length; i++) {
      sheet.setColumnWidth(i, i == 0 ? 46 : 30);
    }
    return Uint8List.fromList(workbook.encode()!);
  }

  Future<Uint8List> report(
    DateTime from,
    DateTime to, {
    String type = 'cashflow',
  }) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Inter-Bold.ttf'),
    );
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );
    final profile = await repository.profile(),
        data = await reportData(from, to, type: type);
    final base = data['base'] as Currency, totals = data['totals'] as DbRow;
    final table = (data['rows'] as List).cast<List<String>>();
    final blue = PdfColor.fromHex('#315CF5'),
        muted = PdfColor.fromHex('#64748B');
    document.addPage(
      pw.MultiPage(
        maxPages: 2500,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'MIZON',
              style: pw.TextStyle(
                fontSize: 24,
                color: blue,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              'SysOne · Offline finance',
              style: pw.TextStyle(color: muted, fontSize: 9),
            ),
          ],
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 24),
          pw.Text(
            '${profile['name']} — $type',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            '${isoDay(from)} — ${isoDay(to)}',
            style: pw.TextStyle(color: muted),
          ),
          pw.SizedBox(height: 24),
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            color: PdfColor.fromHex('#F5F7FB'),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Income: ${Money(number(totals, 'income'), base).format()}',
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Expenses: ${Money(number(totals, 'expense'), base).format()}',
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Net cash flow: ${Money(number(totals, 'net'), base).format()}',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 24),
          if (table.isEmpty)
            pw.Text('No recorded entries in the selected period.')
          else
            pw.TableHelper.fromTextArray(
              headers: (data['headers'] as List).cast<String>(),
              data: table,
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: blue),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.all(7),
              border: null,
              oddRowDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#F5F7FB'),
              ),
            ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Generated on device. Balances use posted entries through the period end. Budget rows describe their entire stated budget period. Net worth uses dated manual exchange rates. Transfers and debt principal are excluded from income and expense totals.',
            style: pw.TextStyle(fontSize: 8, color: muted),
          ),
        ],
      ),
    );
    return document.save();
  }
}
