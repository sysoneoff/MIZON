import 'money.dart';
import 'planning.dart';

class DailyFlow {
  final DateTime day;
  final int income, expense;
  const DailyFlow(this.day, this.income, this.expense);
  int get net => bounded(income - expense);
}

class Insight {
  final String key, reason;
  final Map<String, int> values;
  const Insight(this.key, this.reason, [this.values = const {}]);
}

class FinanceProjection {
  final int projectedExpense, projectedBalance;
  final DateTime? depletionDate;
  final String method;
  const FinanceProjection(
    this.projectedExpense,
    this.projectedBalance,
    this.depletionDate,
    this.method,
  );
}

class FinanceEngine {
  const FinanceEngine();
  int cashFlow(int income, int expense) =>
      bounded(bounded(income) - bounded(expense));
  int? retainedIncomePercent(int income, int expense) {
    bounded(income);
    bounded(expense);
    if (income <= 0) return null;
    return ((BigInt.from(income) - BigInt.from(expense)) *
            BigInt.from(100) ~/
            BigInt.from(income))
        .toInt();
  }

  int? standardDeviation(List<int> values) {
    if (values.length < 2) return null;
    final n = BigInt.from(values.length);
    final sum = values.fold(BigInt.zero, (s, v) => s + BigInt.from(v));
    final squares = values.fold(
      BigInt.zero,
      (s, v) => s + BigInt.from(v) * BigInt.from(v),
    );
    final numerator = squares * n - sum * sum, denominator = n * n;
    final integer = numerator ~/ denominator;
    if (integer == BigInt.zero) {
      return numerator * BigInt.from(4) > denominator ? 1 : 0;
    }
    var root = integer, next = (integer + BigInt.one) ~/ BigInt.two;
    while (next < root) {
      root = next;
      next = (root + integer ~/ root) ~/ BigInt.two;
    }
    final boundary = denominator * (root * BigInt.two + BigInt.one).pow(2);
    final compared = numerator * BigInt.from(4);
    if (compared > boundary || (compared == boundary && root.isOdd)) {
      root += BigInt.one;
    }
    return bounded(root.toInt());
  }

  int average(List<int> values) =>
      values.isEmpty
          ? 0
          : roundRatio(
            values.fold(BigInt.zero, (a, b) => a + BigInt.from(b)),
            BigInt.from(values.length),
          );
  int weightedAverage(List<int> values) {
    if (values.isEmpty) return 0;
    var n = BigInt.zero, d = 0;
    for (var i = 0; i < values.length; i++) {
      n += BigInt.from(values[i]) * BigInt.from(i + 1);
      d += i + 1;
    }
    return roundRatio(n, BigInt.from(d));
  }

  /// Exact integer regression; output is clamped since expense cannot be negative.
  int linearForecast(List<int> values, int stepsAhead) {
    if (values.length < 2 || stepsAhead < 0) {
      throw ArgumentError('Insufficient regression data');
    }
    final n = BigInt.from(values.length);
    var sx = BigInt.zero,
        sy = BigInt.zero,
        sxy = BigInt.zero,
        sxx = BigInt.zero;
    for (var i = 0; i < values.length; i++) {
      final x = BigInt.from(i), y = BigInt.from(values[i]);
      sx += x;
      sy += y;
      sxy += x * y;
      sxx += x * x;
    }
    final den = n * sxx - sx * sx;
    final prediction =
        sy * den +
        (n * sxy - sx * sy) *
            (BigInt.from(values.length - 1 + stepsAhead) * n - sx);
    return roundRatio(prediction, n * den).clamp(0, maxMinor);
  }

  List<int> anomalies(List<int> values) {
    if (values.length < 8) return [];
    final sorted = [...values]..sort();
    final q1 = sorted[(sorted.length - 1) ~/ 4],
        q3 = sorted[((sorted.length - 1) * 3) ~/ 4];
    final thresholdTimes2 =
        BigInt.from(q3) * BigInt.two + BigInt.from(q3 - q1) * BigInt.from(3);
    return values
        .where((v) => BigInt.from(v) * BigInt.two > thresholdTimes2)
        .toList();
  }

  FinanceProjection? forecast(
    List<DailyFlow> flows, {
    required int balance,
    required DateTime today,
    required DateTime trackingSince,
    int plannedNet = 0,
  }) {
    final historyDays =
        civil(today).difference(civil(trackingSince)).inDays + 1;
    final recent =
        flows
            .where(
              (f) =>
                  !civil(
                    f.day,
                  ).isBefore(civil(today).subtract(const Duration(days: 27))) &&
                  !civil(f.day).isAfter(civil(today)),
            )
            .toList();
    if (historyDays < 28 ||
        recent.where((f) => f.income != 0 || f.expense != 0).length < 14) {
      return null;
    }
    final map = {for (final flow in recent) civil(flow.day): flow};
    final series = List.generate(
      28,
      (i) =>
          map[civil(today).subtract(Duration(days: 27 - i))] ??
          DailyFlow(civil(today), 0, 0),
    );
    final expense = weightedAverage(series.map((s) => s.expense).toList());
    final net = average(series.map((s) => s.net).toList());
    final days = daysInMonth(today.year, today.month) - today.day;
    final projection = bounded(balance + bounded(net * days) + plannedNet);
    final depletion =
        net < 0 && balance > 0
            ? civil(today).add(Duration(days: (balance + (-net) - 1) ~/ (-net)))
            : null;
    return FinanceProjection(
      bounded(expense * days),
      projection,
      depletion,
      '28-day weighted expense and average net flow; excludes planned obligations and is an estimate',
    );
  }

  int? healthScore({
    required int observedDays,
    required int income,
    required int expense,
    required int liquidAssets,
    required int overdueCount,
  }) {
    if (observedDays < 90 || income <= 0) return null;
    final saving = ((income - expense) * 100 ~/ income).clamp(0, 40);
    final buffer =
        expense > 0 ? (liquidAssets * 30 ~/ expense).clamp(0, 40) : 40;
    return (saving + buffer + (20 - overdueCount * 5).clamp(0, 20)).clamp(
      0,
      100,
    );
  }

  List<Insight> explain({
    required int income,
    required int expense,
    required int previousExpense,
    required int observedDays,
    required List<int> expenseAmounts,
  }) {
    final result = <Insight>[];
    if (observedDays < 28) {
      return [
        const Insight(
          'more_history',
          'Forecasts require 28 tracked days and 14 active days.',
        ),
      ];
    }
    if (income > 0 && expense > income) {
      result.add(
        Insight(
          'negative_cashflow',
          'Recorded expenses exceed recorded income.',
          {'income': income, 'expense': expense},
        ),
      );
    }
    if (previousExpense > 0 && expense * 100 > previousExpense * 120) {
      result.add(
        Insight(
          'expense_growth',
          'Expenses are over 20% higher than the comparable previous period.',
          {'current': expense, 'previous': previousExpense},
        ),
      );
    }
    final odd = anomalies(expenseAmounts);
    if (odd.isNotEmpty) {
      result.add(
        Insight(
          'unusual_expenses',
          'Amounts exceed the third quartile plus 1.5 times the interquartile range. Review for accuracy.',
          {'count': odd.length},
        ),
      );
    }
    if (income > 0 && income > expense) {
      result.add(
        Insight(
          'positive_cashflow',
          'Recorded income exceeds recorded expenses. Review upcoming obligations before funding a savings goal.',
          {'surplus': income - expense},
        ),
      );
    }
    return result;
  }

  List<int> downsample(List<int> values, int maxPoints) {
    if (maxPoints < 2) throw ArgumentError('At least two points');
    if (values.length <= maxPoints) return values;
    return List.generate(
      maxPoints,
      (i) => values[i * (values.length - 1) ~/ (maxPoints - 1)],
    );
  }
}

class FrequencyCandidate {
  final String name;
  final int intervalDays, count;
  const FrequencyCandidate(this.name, this.intervalDays, this.count);
}

List<FrequencyCandidate> detectRecurring(Map<String, List<DateTime>> groups) {
  final result = <FrequencyCandidate>[];
  for (final group in groups.entries) {
    if (group.value.length < 3) continue;
    final dates = group.value.map(civil).toList()..sort();
    final gaps = List.generate(
      dates.length - 1,
      (i) => dates[i + 1].difference(dates[i]).inDays,
    );
    final mean = gaps.reduce((a, b) => a + b) ~/ gaps.length;
    if (mean > 0 && gaps.every((g) => (g - mean).abs() <= 3)) {
      result.add(FrequencyCandidate(group.key, mean, dates.length));
    }
  }
  return result;
}
