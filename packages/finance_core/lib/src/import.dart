import 'money.dart';

class CsvCodec {
  const CsvCodec();
  List<List<String>> decode(String text, {String delimiter = ','}) {
    if (text.length > 20000000) throw ArgumentError('CSV exceeds 20 MB');
    if (delimiter.length != 1) throw ArgumentError('One delimiter required');
    final rows = <List<String>>[], row = <String>[];
    var cell = StringBuffer(), quoted = false, closed = false;
    final input = text.replaceFirst('\uFEFF', '');
    for (var i = 0; i < input.length; i++) {
      final c = input[i];
      if (quoted) {
        if (c == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            quoted = false;
            closed = true;
          }
        } else {
          cell.write(c);
        }
      } else if (c == '"' && cell.isEmpty && !closed) {
        quoted = true;
      } else if (c == delimiter) {
        row.add(cell.toString());
        cell = StringBuffer();
        closed = false;
      } else if (c == '\n' || c == '\r') {
        if (c == '\r' && i + 1 < input.length && input[i + 1] == '\n') i++;
        row.add(cell.toString());
        rows.add([...row]);
        row.clear();
        cell = StringBuffer();
        closed = false;
      } else {
        if (closed && c.trim().isNotEmpty) {
          throw const FormatException('Characters after closing quote');
        }
        cell.write(c);
      }
      if (rows.length > 100000 || row.length > 100) {
        throw ArgumentError('CSV structure exceeds safe limits');
      }
    }
    if (quoted) throw const FormatException('Unterminated quoted CSV field');
    if (cell.isNotEmpty || row.isNotEmpty) {
      row.add(cell.toString());
      rows.add(row);
    }
    return rows;
  }

  String encode(List<List<String>> rows) => rows
      .map(
        (r) => r
            .map((value) {
              // Spreadsheet formula injection protection applies even to user-entered text.
              var v =
                  RegExp(r'^[\s]*[=+@-]').hasMatch(value) ? "'$value" : value;
              if (v.contains(RegExp('[,"\r\n]'))) {
                v = '"${v.replaceAll('"', '""')}"';
              }
              return v;
            })
            .join(','),
      )
      .join('\r\n');
}

class ImportRow {
  final int line;
  final String title, kind;
  final DateTime? date;
  final Money? amount;
  final List<String> errors;
  final bool duplicate;
  const ImportRow(
    this.line,
    this.title,
    this.kind,
    this.date,
    this.amount,
    this.errors,
    this.duplicate,
  );
  bool get valid => errors.isEmpty && amount != null && date != null;
  String get fingerprint =>
      '${date?.toIso8601String().substring(0, 10)}|$kind|${amount?.currency.code}|${amount?.minor}|${title.trim().toLowerCase()}';
}

class ImportEngine {
  const ImportEngine();
  List<ImportRow> preview(
    List<List<String>> rows,
    Map<String, int> columns,
    Currency currency, {
    Set<String> existing = const {},
  }) {
    for (final key in ['date', 'title', 'amount', 'kind']) {
      if (!columns.containsKey(key)) throw ArgumentError('Missing $key column');
    }
    if (columns.values.any((i) => i < 0)) throw ArgumentError('Invalid column');
    final seen = {...existing};
    return List.generate(rows.length, (i) {
      String value(String key) =>
          columns[key]! < rows[i].length ? rows[i][columns[key]!].trim() : '';
      final errors = <String>[];
      final dateText = value('date');
      DateTime? date;
      if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateText)) {
        errors.add('date_must_be_iso');
      } else {
        date = DateTime.tryParse(dateText);
        if (date == null ||
            date.toIso8601String().substring(0, 10) != dateText) {
          date = null;
          errors.add('invalid_date');
        }
      }
      Money? amount;
      try {
        amount = Money.parse(value('amount'), currency);
        if (amount.minor <= 0) errors.add('positive_amount_required');
      } catch (_) {
        errors.add('invalid_amount');
      }
      final kind = value('kind').toLowerCase(), title = value('title');
      if (!['income', 'expense', 'refund'].contains(kind)) {
        errors.add('unsupported_kind');
      }
      if (title.isEmpty || title.length > 500) errors.add('invalid_title');
      final item = ImportRow(i + 2, title, kind, date, amount, errors, false);
      final duplicate = seen.contains(item.fingerprint);
      if (item.valid) seen.add(item.fingerprint);
      return ImportRow(item.line, title, kind, date, amount, errors, duplicate);
    });
  }
}
