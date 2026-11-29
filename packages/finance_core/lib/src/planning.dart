import 'money.dart';

DateTime civil(DateTime d) => DateTime.utc(d.year, d.month, d.day);
int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;
DateTime addMonths(DateTime anchor, int months, {int? anchorDay}) {
  final first = DateTime.utc(anchor.year, anchor.month + months, 1);
  final wanted = anchorDay ?? anchor.day;
  return DateTime.utc(
    first.year,
    first.month,
    wanted.clamp(1, daysInMonth(first.year, first.month)),
  );
}

class BudgetResult {
  final int limit, spent, remaining, safeDaily;
  final List<int> crossedThresholds;
  const BudgetResult(
    this.limit,
    this.spent,
    this.remaining,
    this.safeDaily,
    this.crossedThresholds,
  );
}

class BudgetEngine {
  const BudgetEngine();
  BudgetResult evaluate({
    required int limit,
    required int eligibleExpenses,
    required DateTime endInclusive,
    required DateTime today,
    int carry = 0,
    List<int> thresholds = const [80, 90, 100],
  }) {
    if (limit < 0 || carry < 0 || thresholds.any((t) => t < 1 || t > 100)) {
      throw ArgumentError('Invalid budget');
    }
    final adjusted = bounded(limit + carry);
    final spent = eligibleExpenses.clamp(0, maxMinor);
    final remaining = bounded(adjusted - spent);
    final days = civil(endInclusive).difference(civil(today)).inDays + 1;
    final safe = days <= 0 || remaining <= 0 ? 0 : remaining ~/ days;
    return BudgetResult(
      adjusted,
      spent,
      remaining,
      safe,
      thresholds
          .where(
            (t) =>
                adjusted > 0 &&
                BigInt.from(spent) * BigInt.from(100) >=
                    BigInt.from(adjusted) * BigInt.from(t),
          )
          .toList(),
    );
  }
}

class SavingsPlan {
  final int remaining, daily, weekly, monthly;
  final bool reached, overdue;
  const SavingsPlan(
    this.remaining,
    this.daily,
    this.weekly,
    this.monthly,
    this.reached,
    this.overdue,
  );
}

class SavingsEngine {
  const SavingsEngine();
  SavingsPlan plan(int target, int saved, DateTime deadline, DateTime today) {
    if (target <= 0 || saved < 0) throw ArgumentError('Invalid savings goal');
    final remaining = (target - saved).clamp(0, maxMinor);
    final days = civil(deadline).difference(civil(today)).inDays + 1;
    int ceilDiv(int a, int b) => (a + b - 1) ~/ b;
    return SavingsPlan(
      remaining,
      days > 0 ? ceilDiv(remaining, days) : 0,
      days > 0 ? ceilDiv(remaining * 7, days) : 0,
      days > 0 ? ceilDiv(remaining * 30, days) : 0,
      remaining == 0,
      days <= 0 && remaining > 0,
    );
  }

  DateTime? estimateCompletion(
    int remaining,
    int contributed,
    int observedDays,
    DateTime today,
  ) {
    if (remaining <= 0) return civil(today);
    if (observedDays < 28 || contributed <= 0) return null;
    return civil(today).add(
      Duration(
        days: (remaining * observedDays + contributed - 1) ~/ contributed,
      ),
    );
  }
}

enum LoanMethod { annuity, differentiated }

class LoanInstallment {
  final int number, principal, interest, fee;
  final DateTime due;
  const LoanInstallment(
    this.number,
    this.due,
    this.principal,
    this.interest, {
    this.fee = 0,
  });
  int get total => bounded(principal + interest + fee);
}

class CreditEngine {
  const CreditEngine();
  List<LoanInstallment> schedule({
    required int principal,
    required int months,
    required DecimalRatio annualPercent,
    required DateTime firstDue,
    LoanMethod method = LoanMethod.annuity,
    int downPayment = 0,
    int monthlyFee = 0,
  }) {
    if (principal <= 0 ||
        months < 1 ||
        months > 600 ||
        downPayment < 0 ||
        downPayment >= principal ||
        annualPercent.numerator < BigInt.zero ||
        monthlyFee < 0 ||
        annualPercent.numerator >
            annualPercent.denominator * BigInt.from(1000)) {
      throw ArgumentError('Invalid loan terms');
    }
    bounded(principal);
    bounded(downPayment);
    bounded(monthlyFee);
    final financed = bounded(principal - downPayment);
    final a = annualPercent.numerator;
    final b = annualPercent.denominator * BigInt.from(1200);
    int payment;
    if (a == BigInt.zero) {
      payment = (financed + months - 1) ~/ months;
    } else {
      final top = (b + a).pow(months);
      payment = roundRatio(
        BigInt.from(financed) * a * top,
        b * (top - b.pow(months)),
      );
    }
    var outstanding = financed;
    final result = <LoanInstallment>[];
    for (var i = 0; i < months; i++) {
      final interest = roundRatio(BigInt.from(outstanding) * a, b);
      var principalPart =
          method == LoanMethod.annuity
              ? payment - interest
              : (financed + months - 1) ~/ months;
      principalPart = principalPart.clamp(0, outstanding);
      if (i == months - 1) principalPart = outstanding;
      outstanding -= principalPart;
      final part = LoanInstallment(
        i + 1,
        addMonths(firstDue, i),
        principalPart,
        interest,
        fee: monthlyFee,
      );
      part.total; // Reject an unrepresentable installment before a loan can be saved.
      result.add(part);
    }
    return result;
  }

  List<LoanInstallment> rescheduleAfterPrepayment({
    required int outstanding,
    required int prepayment,
    required int remainingMonths,
    required DecimalRatio annualPercent,
    required DateTime nextDue,
    LoanMethod method = LoanMethod.annuity,
  }) {
    if (prepayment < 0 || prepayment > outstanding) {
      throw ArgumentError('Invalid prepayment');
    }
    if (prepayment == outstanding) return [];
    return schedule(
      principal: outstanding - prepayment,
      months: remainingMonths,
      annualPercent: annualPercent,
      firstDue: nextDue,
      method: method,
    );
  }
}

enum Frequency { daily, weekly, monthly, yearly }

class RecurringRule {
  final String id;
  final DateTime start;
  final DateTime? end;
  final Frequency frequency;
  final int interval;
  final bool autoPost, paused;
  RecurringRule({
    required this.id,
    required DateTime start,
    this.end,
    required this.frequency,
    this.interval = 1,
    this.autoPost = false,
    this.paused = false,
  }) : start = civil(start) {
    if (interval < 1 ||
        interval > 366 ||
        (end != null && civil(end!).isBefore(this.start))) {
      throw ArgumentError('Invalid recurrence');
    }
  }
}

class Occurrence {
  final String id, ruleId;
  final DateTime date;
  final bool autoPost;
  const Occurrence(this.id, this.ruleId, this.date, this.autoPost);
}

class RecurringEngine {
  const RecurringEngine();
  List<Occurrence> due(
    RecurringRule rule,
    DateTime through, {
    Set<String> existing = const {},
    int maxOccurrences = 5000,
  }) {
    if (rule.paused) return [];
    final cutoff = civil(through);
    final result = <Occurrence>[];
    for (var n = 0; ; n++) {
      DateTime date;
      switch (rule.frequency) {
        case Frequency.daily:
          date = rule.start.add(Duration(days: n * rule.interval));
        case Frequency.weekly:
          date = rule.start.add(Duration(days: n * rule.interval * 7));
        case Frequency.monthly:
          date = addMonths(rule.start, n * rule.interval);
        case Frequency.yearly:
          date = addMonths(rule.start, n * rule.interval * 12);
      }
      if (date.isAfter(cutoff) ||
          (rule.end != null && date.isAfter(civil(rule.end!)))) {
        break;
      }
      final id = '${rule.id}:${date.toIso8601String().substring(0, 10)}';
      if (!existing.contains(id)) {
        result.add(Occurrence(id, rule.id, date, rule.autoPost));
      }
      if (n >= maxOccurrences) {
        throw StateError('Recurrence catch-up exceeds safe batch size');
      }
    }
    return result;
  }
}

class DebtEngine {
  const DebtEngine();
  int paymentTotal(int principal, int interest, {int fee = 0}) {
    if (principal < 0 || interest < 0 || fee < 0) {
      throw ArgumentError('Payment components cannot be negative');
    }
    return bounded(bounded(principal) + bounded(interest) + bounded(fee));
  }

  int remaining(int principal, Iterable<int> payments) {
    if (principal <= 0 || payments.any((p) => p < 0)) {
      throw ArgumentError('Invalid debt');
    }
    final paid = payments.fold(0, (a, b) => bounded(a + b));
    if (paid > principal) throw ArgumentError('Overpayment');
    return principal - paid;
  }

  String status(int remaining, DateTime due, DateTime today) =>
      remaining == 0
          ? 'paid'
          : civil(due).isBefore(civil(today))
          ? 'overdue'
          : 'active';
}
