import 'package:finance_core/finance_core.dart';
import 'package:flutter/widgets.dart';

class FormatPreferences extends InheritedWidget {
  final Map<String, String> values;
  const FormatPreferences({
    super.key,
    required this.values,
    required super.child,
  });
  static Map<String, String> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormatPreferences>()?.values ??
      const {};
  @override
  bool updateShouldNotify(FormatPreferences oldWidget) =>
      oldWidget.values != values;
}

extension FinancialFormats on BuildContext {
  String moneyLabel(Money money, {bool includeCode = true}) {
    final normal = money.format(includeCode: false);
    final format = FormatPreferences.of(this)['number_format'] ?? '1 234.56';
    final value = switch (format) {
      '1.234,56' =>
        normal.replaceAll('.', '|').replaceAll(' ', '.').replaceAll('|', ','),
      '1,234.56' => normal.replaceAll(' ', ','),
      _ => normal,
    };
    return includeCode ? '$value ${money.currency.code}' : value;
  }

  String dateLabel(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    final y = date.year.toString().padLeft(4, '0'),
        m = date.month.toString().padLeft(2, '0'),
        d = date.day.toString().padLeft(2, '0');
    return switch (FormatPreferences.of(this)['date_format']) {
      'DD.MM.YYYY' => '$d.$m.$y',
      'MM/DD/YYYY' => '$m/$d/$y',
      _ => '$y-$m-$d',
    };
  }
}
