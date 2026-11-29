import 'money.dart';
import 'planning.dart';

String normalizeText(String value) {
  const cyrillic = {
    'а': 'a',
    'б': 'b',
    'в': 'v',
    'г': 'g',
    'д': 'd',
    'е': 'e',
    'ё': 'yo',
    'ж': 'j',
    'з': 'z',
    'и': 'i',
    'й': 'y',
    'к': 'k',
    'л': 'l',
    'м': 'm',
    'н': 'n',
    'о': 'o',
    'п': 'p',
    'р': 'r',
    'с': 's',
    'т': 't',
    'у': 'u',
    'ф': 'f',
    'х': 'x',
    'ц': 'ts',
    'ч': 'ch',
    'ш': 'sh',
    'щ': 'sh',
    'ъ': '',
    'ь': '',
    'ы': 'i',
    'э': 'e',
    'ю': 'yu',
    'я': 'ya',
    'ў': 'o',
    'қ': 'q',
    'ғ': 'g',
    'ҳ': 'h',
  };
  return value
      .toLowerCase()
      .split('')
      .map((c) => cyrillic[c] ?? c)
      .join()
      .replaceAll(RegExp("[‘’ʻʼ`']"), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

int levenshtein(String a, String b) {
  if (a == b) return 0;
  var previous = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 0; i < a.length; i++) {
    final current = List<int>.filled(b.length + 1, 0)..[0] = i + 1;
    for (var j = 0; j < b.length; j++) {
      final insert = current[j] + 1, delete = previous[j + 1] + 1;
      final replace = previous[j] + (a[i] == b[j] ? 0 : 1);
      current[j + 1] =
          insert < delete
              ? (insert < replace ? insert : replace)
              : (delete < replace ? delete : replace);
    }
    previous = current;
  }
  return previous.last;
}

class CategoryRule {
  final String keyword, categoryId;

  /// 0 personal, 1 approved correction, 2 exact keyword, 3 synonym.
  final int priority;
  const CategoryRule(this.keyword, this.categoryId, {this.priority = 0});
}

class CategoryMatch {
  final String? categoryId;
  final String reason;
  final bool uncertain;
  const CategoryMatch(this.categoryId, this.reason, {this.uncertain = false});
}

class CategoryEngine {
  final List<CategoryRule> userRules;
  const CategoryEngine({this.userRules = const []});
  static void validateHierarchy(
    Map<String, String?> parents,
    String category,
    String? parent,
  ) {
    final visited = <String>{category};
    var current = parent;
    while (current != null) {
      if (!visited.add(current)) {
        throw ArgumentError('A category cannot contain a hierarchy cycle');
      }
      current = parents[current];
    }
  }

  static const words = <String, List<String>>{
    'food': [
      'ovqat',
      'oziq',
      'oziqovqat',
      'tushlik',
      'non',
      'kafe',
      'restoran',
      'obed',
      'eda',
      'produkti',
      'food',
      'lunch',
      'grocery',
      'groceries',
      'dinner',
      'coffee',
      'qahva',
    ],
    'transport': [
      'benzin',
      'taksi',
      'taxi',
      'metro',
      'avtobus',
      'yoqilgi',
      'fuel',
      'gas',
      'transport',
      'avtobus',
      'benzine',
    ],
    'home': [
      'ijara',
      'uy',
      'kommunal',
      'elektr',
      'gaz',
      'rent',
      'housing',
      'utilities',
      'kvartira',
      'arenda',
    ],
    'health': [
      'dori',
      'dorixona',
      'shifoxona',
      'apteka',
      'lekarstvo',
      'health',
      'medicine',
      'pharmacy',
    ],
    'shopping': ['kiyim', 'xarid', 'shopping', 'clothes', 'odejda', 'magazin'],
    'education': [
      'kurs',
      'kitob',
      'oqish',
      'talim',
      'education',
      'book',
      'ucheba',
    ],
    'entertainment': [
      'oyin',
      'kino',
      'game',
      'cinema',
      'steam',
      'fortnite',
      'razvlechenie',
    ],
    'salary': ['maosh', 'oylik', 'ishhaqi', 'salary', 'wage', 'zarplata'],
    'business': [
      'mijoz',
      'loyiha',
      'freelance',
      'client',
      'project',
      'biznes',
      'business',
    ],
    'gift': ['sovga', 'hadya', 'gift', 'podarok'],
  };
  CategoryMatch classify(String input) {
    final normalized = normalizeText(input);
    final tokens =
        normalized
            .split(RegExp(r'[^a-z0-9]+'))
            .where((s) => s.isNotEmpty)
            .toSet();
    final rules = [...userRules]
      ..sort((a, b) => a.priority.compareTo(b.priority));
    for (final priority in [0, 1]) {
      final matches =
          rules
              .where(
                (r) =>
                    r.priority == priority &&
                    (tokens.contains(normalizeText(r.keyword)) ||
                        (' $normalized ').contains(
                          ' ${normalizeText(r.keyword)} ',
                        )),
              )
              .toList();
      final categories = matches.map((m) => m.categoryId).toSet();
      if (categories.length == 1) {
        return CategoryMatch(
          categories.first,
          priority == 0 ? 'personal_rule' : 'approved_rule',
        );
      }
      if (categories.length > 1) {
        return const CategoryMatch(null, 'conflicting_rules', uncertain: true);
      }
    }
    final exact = <String>{};
    for (final group in words.entries) {
      if (group.value.any(tokens.contains)) exact.add(group.key);
    }
    if (exact.length == 1) return CategoryMatch(exact.first, 'keyword');
    if (exact.length > 1) {
      return const CategoryMatch(null, 'multiple_categories', uncertain: true);
    }
    final fuzzy = <String>{};
    for (final token in tokens.where(
      (t) => t.length >= 5 && !RegExp(r'\d').hasMatch(t),
    )) {
      for (final group in words.entries) {
        if (group.value.any(
          (word) => word.length >= 5 && levenshtein(token, word) == 1,
        )) {
          fuzzy.add(group.key);
        }
      }
    }
    if (fuzzy.length == 1) {
      return CategoryMatch(fuzzy.first, 'spelling_variant', uncertain: true);
    }
    return const CategoryMatch(null, 'manual_category', uncertain: true);
  }
}

class ParsedTransaction {
  final String raw, title;
  final Money? amount;
  final DateTime? date;
  final String kind;
  final CategoryMatch category;
  final List<String> issues;
  const ParsedTransaction({
    required this.raw,
    required this.title,
    required this.amount,
    required this.date,
    required this.kind,
    required this.category,
    required this.issues,
  });
  bool get requiresCorrection =>
      amount == null || date == null || issues.isNotEmpty;
}

class SmartParserEngine {
  final CategoryEngine categories;
  const SmartParserEngine({this.categories = const CategoryEngine()});

  List<ParsedTransaction> parse(
    String input, {
    Currency currency = Currency.uzs,
    required DateTime today,
  }) {
    if (input.length > 20000) throw ArgumentError('Text is too long');
    // A comma directly between digits is kept for decimal/ambiguity validation.
    final parts = input
        .split(RegExp(r'[,;\n](?!\d)|\s+(?:va|and|i)\s+(?=[a-zA-Zа-яА-Яўқғҳ])'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);
    return parts.map((raw) {
      var text = normalizeText(raw);
      final issues = <String>[];
      DateTime? date = civil(today);
      if (RegExp(r'\b(kecha|vchera|yesterday)\b').hasMatch(text)) {
        date = date.subtract(const Duration(days: 1));
      }
      if (RegExp(r'\b(ertaga|zavtra|tomorrow)\b').hasMatch(text)) {
        date = date.add(const Duration(days: 1));
        issues.add('future_date');
      }
      final explicitDate = RegExp(
        r'\b(\d{4})-(\d{2})-(\d{2})\b',
      ).firstMatch(text);
      if (explicitDate != null) {
        final y = int.parse(explicitDate[1]!),
            m = int.parse(explicitDate[2]!),
            d = int.parse(explicitDate[3]!);
        final parsed = DateTime.utc(y, m, d);
        if (parsed.year != y || parsed.month != m || parsed.day != d) {
          date = null;
          issues.add('invalid_date');
        } else {
          date = parsed;
        }
        text = text.replaceRange(explicitDate.start, explicitDate.end, '');
      } else if (RegExp(r'\d{1,2}[/.]\d{1,2}[/.]\d{2,4}').hasMatch(text)) {
        date = null;
        issues.add('ambiguous_date');
      }
      var target = currency;
      if (RegExp(r'\busd\b|\$|dollar').hasMatch(text)) {
        target = Currency.usd;
      } else if (RegExp(r'\beur\b|€|yevro|evro').hasMatch(text)) {
        target = Currency.eur;
      } else if (RegExp(r'\brub\b|₽|rubl').hasMatch(text)) {
        target = Currency.rub;
      } else if (RegExp(r'\buzs\b|\bsom\b|сўм').hasMatch(text)) {
        target = Currency.uzs;
      }
      final amounts =
          RegExp(
            r'(?<![\w.])(-?\d+(?:[ \u00a0]\d{3})*(?:[.,]\d+)?)\s*(milliard|billion|mlrd|million|milliona|mln|ming|tisyach|tis|tys|thousand|k|m|b)?\b',
          ).allMatches(text).toList();
      Money? amount;
      if (amounts.length != 1) {
        issues.add(amounts.isEmpty ? 'missing_amount' : 'multiple_amounts');
      } else {
        final match = amounts.single;
        var number = match[1]!.replaceAll(RegExp(r'[ \u00a0]'), '');
        final unit = match[2] ?? '';
        if (number.startsWith('-')) issues.add('negative_amount');
        if (number.contains(',') && number.split(',').last.length == 3) {
          issues.add('ambiguous_amount');
        } else {
          number = number.replaceAll(',', '.');
          try {
            final ratio = DecimalRatio.parse(number);
            final multiplier = switch (unit) {
              'ming' ||
              'tisyach' ||
              'tis' ||
              'tys' ||
              'thousand' ||
              'k' => 1000,
              'million' || 'milliona' || 'mln' || 'm' => 1000000,
              'milliard' || 'billion' || 'mlrd' || 'b' => 1000000000,
              _ => 1,
            };
            final scaled =
                ratio.numerator * BigInt.from(multiplier * target.factor);
            if (scaled % ratio.denominator != BigInt.zero) {
              issues.add('excess_precision');
            } else {
              final minor = roundRatio(scaled, ratio.denominator);
              if (minor <= 0) {
                issues.add('positive_amount_required');
              } else {
                amount = Money(minor, target);
              }
            }
          } catch (_) {
            issues.add('invalid_amount');
          }
        }
      }
      final classification = categories.classify(text);
      final income = RegExp(
        r'\b(daromad|tushdi|oldim|maosh|oylik|salary|income|earned|received|zarplata|doxod)\b',
      ).hasMatch(text);
      final expense = RegExp(
        r'\b(xarajat|sarfladim|toladim|spent|paid|rasxod|potratil)\b',
      ).hasMatch(text);
      if (income && expense) issues.add('ambiguous_direction');
      return ParsedTransaction(
        raw: raw,
        title: raw,
        amount: amount,
        date: date,
        kind: income && !expense ? 'income' : 'expense',
        category: classification,
        issues: issues,
      );
    }).toList();
  }
}
