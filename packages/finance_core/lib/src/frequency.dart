import 'money.dart';
import 'planning.dart';

class ExpenseSample {
  final String title, currency;
  final int minor;
  final int decimals;
  final DateTime date;
  const ExpenseSample(
    this.title,
    this.currency,
    this.minor,
    this.date, {
    this.decimals = 2,
  });
}

class RepeatedExpense {
  final String title, currency;
  final int minor, count, intervalDays;
  final int decimals;
  const RepeatedExpense(
    this.title,
    this.currency,
    this.minor,
    this.count,
    this.intervalDays, {
    this.decimals = 2,
  });
}

/// Suggestions only: equal original amounts, equal titles, at least three dates,
/// and adjacent gaps within three days of the median interval.
class FrequencyEngine {
  const FrequencyEngine();
  List<RepeatedExpense> detect(List<ExpenseSample> samples) {
    final groups = <String, List<ExpenseSample>>{};
    for (final sample in samples) {
      bounded(sample.minor);
      if (sample.minor <= 0) continue;
      final key =
          '${sample.title.trim().toLowerCase()}\u0000${sample.currency}\u0000${sample.minor}';
      groups.putIfAbsent(key, () => []).add(sample);
    }
    final result = <RepeatedExpense>[];
    for (final group in groups.values) {
      final dates = group.map((s) => civil(s.date)).toSet().toList()..sort();
      if (dates.length < 3) continue;
      final gaps = List.generate(
        dates.length - 1,
        (i) => dates[i + 1].difference(dates[i]).inDays,
      )..sort();
      final median = gaps[gaps.length ~/ 2];
      final tolerance = median < 7 ? 0 : 3;
      if (gaps.any((gap) => (gap - median).abs() > tolerance)) continue;
      result.add(
        RepeatedExpense(
          group.first.title,
          group.first.currency,
          group.first.minor,
          dates.length,
          median,
          decimals: group.first.decimals,
        ),
      );
    }
    result.sort((a, b) => b.count.compareTo(a.count));
    return result;
  }
}
