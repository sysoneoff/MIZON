/// No floating point values enter accounting. Half-to-even is used at every
/// explicit currency boundary. All stored minor values fit signed SQLite ints.
const maxMinor = 9000000000000000;

int bounded(int value) {
  if (value.abs() > maxMinor) {
    throw RangeError('Money exceeds the supported range');
  }
  return value;
}

int roundRatio(BigInt numerator, BigInt denominator) {
  if (denominator <= BigInt.zero) {
    throw ArgumentError('Positive denominator required');
  }
  final negative = numerator.isNegative;
  final n = numerator.abs();
  var q = n ~/ denominator;
  final twiceRemainder = (n % denominator) * BigInt.two;
  if (twiceRemainder > denominator ||
      (twiceRemainder == denominator && q.isOdd)) {
    q += BigInt.one;
  }
  final result = negative ? -q : q;
  if (result.abs() > BigInt.from(maxMinor)) throw RangeError('Money overflow');
  return result.toInt();
}

class Currency {
  final String code;
  final int decimals;
  const Currency(this.code, this.decimals);
  int get factor => BigInt.from(10).pow(decimals).toInt();
  static const uzs = Currency('UZS', 2);
  static const usd = Currency('USD', 2);
  static const eur = Currency('EUR', 2);
  static const rub = Currency('RUB', 2);
  static const defaults = [uzs, usd, eur, rub];
}

class DecimalRatio {
  final BigInt numerator;
  final BigInt denominator;
  DecimalRatio._(this.numerator, this.denominator);

  factory DecimalRatio(BigInt numerator, BigInt denominator) {
    if (denominator <= BigInt.zero) throw ArgumentError('Invalid denominator');
    final gcd = numerator.abs().gcd(denominator);
    return DecimalRatio._(numerator ~/ gcd, denominator ~/ gcd);
  }

  factory DecimalRatio.parse(String input) {
    final clean = input.trim();
    if (!RegExp(r'^-?\d+(\.\d{1,12})?$').hasMatch(clean)) {
      throw FormatException(
        'Use a decimal point, with at most 12 decimal places',
      );
    }
    final negative = clean.startsWith('-');
    final parts = clean.replaceFirst('-', '').split('.');
    final fraction = parts.length == 2 ? parts[1] : '';
    var n = BigInt.parse(parts.first + fraction);
    if (negative) n = -n;
    return DecimalRatio(n, BigInt.from(10).pow(fraction.length));
  }

  factory DecimalRatio.one() => DecimalRatio(BigInt.one, BigInt.one);
  DecimalRatio get inverse {
    if (numerator <= BigInt.zero) {
      throw ArgumentError('Positive exchange rate required');
    }
    return DecimalRatio(denominator, numerator);
  }

  int apply(int value) =>
      roundRatio(BigInt.from(value) * numerator, denominator);
  String get storage => '$numerator/$denominator';
  factory DecimalRatio.fromStorage(String input) {
    final parts = input.split('/');
    if (parts.length != 2) throw const FormatException('Invalid ratio');
    return DecimalRatio(BigInt.parse(parts[0]), BigInt.parse(parts[1]));
  }
}

class Money {
  final int minor;
  final Currency currency;
  Money(int value, this.currency) : minor = bounded(value);

  factory Money.parse(String input, Currency currency) {
    final ratio = DecimalRatio.parse(
      input.replaceAll(RegExp(r'[ \u00a0\u202f]'), ''),
    );
    final scaled = ratio.numerator * BigInt.from(currency.factor);
    if (scaled % ratio.denominator != BigInt.zero) {
      throw FormatException('Maximum ${currency.decimals} decimal places');
    }
    return Money(roundRatio(scaled, ratio.denominator), currency);
  }

  Money operator +(Money other) {
    _same(other);
    return Money(bounded(minor + other.minor), currency);
  }

  Money operator -(Money other) {
    _same(other);
    return Money(bounded(minor - other.minor), currency);
  }

  Money convert(Currency target, DecimalRatio rate) {
    if (rate.numerator <= BigInt.zero) {
      throw ArgumentError('Invalid exchange rate');
    }
    return Money(
      roundRatio(
        BigInt.from(minor) * rate.numerator * BigInt.from(target.factor),
        rate.denominator * BigInt.from(currency.factor),
      ),
      target,
    );
  }

  void _same(Money other) {
    if (currency.code != other.currency.code) {
      throw ArgumentError('Currency mismatch');
    }
  }

  String get decimal {
    final digits = minor.abs().toString().padLeft(currency.decimals + 1, '0');
    final sign = minor < 0 ? '-' : '';
    if (currency.decimals == 0) return '$sign$digits';
    return '$sign${digits.substring(0, digits.length - currency.decimals)}.${digits.substring(digits.length - currency.decimals)}';
  }

  String format({bool includeCode = true, bool trimZeros = true}) {
    var parts = decimal.split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]} ',
    );
    var fraction = parts.length > 1 ? parts[1] : '';
    if (trimZeros) fraction = fraction.replaceAll(RegExp(r'0+$'), '');
    final number = fraction.isEmpty ? whole : '$whole.$fraction';
    return includeCode ? '$number ${currency.code}' : number;
  }
}
