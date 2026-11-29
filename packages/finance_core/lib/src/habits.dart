import 'money.dart';
import 'planning.dart';

class ChallengeProgress {
  final int saved, target, elapsedDays, totalDays;
  final bool completed, expired;
  const ChallengeProgress(
    this.saved,
    this.target,
    this.elapsedDays,
    this.totalDays,
    this.completed,
    this.expired,
  );
  int get percentage =>
      target <= 0
          ? 0
          : (BigInt.from(saved.clamp(0, maxMinor)) *
                  BigInt.from(100) ~/
                  BigInt.from(target))
              .toInt()
              .clamp(0, 100);
}

/// Optional bookkeeping milestones. No reward depends on avoiding essential needs.
class HabitEngine {
  const HabitEngine();
  int longestStreak(List<DateTime> recordedDays) {
    final days = recordedDays.map(civil).toSet().toList()..sort();
    var best = 0, current = 0;
    DateTime? last;
    for (final day in days) {
      current =
          last != null && day.difference(last).inDays == 1 ? current + 1 : 1;
      if (current > best) best = current;
      last = day;
    }
    return best;
  }

  int level(int recordedTransactions) {
    if (recordedTransactions < 0) throw ArgumentError('Invalid activity count');
    return 1 + recordedTransactions ~/ 25;
  }

  ChallengeProgress challenge({
    required int netSaved,
    required int target,
    required DateTime start,
    required DateTime end,
    required DateTime today,
  }) {
    if (target <= 0 || civil(end).isBefore(civil(start))) {
      throw ArgumentError('Invalid savings challenge');
    }
    bounded(netSaved);
    bounded(target);
    final days = civil(end).difference(civil(start)).inDays + 1;
    final elapsed = (civil(today).difference(civil(start)).inDays + 1).clamp(
      0,
      days,
    );
    return ChallengeProgress(
      netSaved,
      target,
      elapsed,
      days,
      netSaved >= target,
      civil(today).isAfter(civil(end)) && netSaved < target,
    );
  }
}
