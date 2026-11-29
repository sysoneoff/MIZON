import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

void main() {
  group('Exact money', () {
    for (final item
        in <String, int>{
          '0': 0,
          '0.01': 1,
          '1.23': 123,
          '150 000': 15000000,
          '-0.01': -1,
          '90000000000000': maxMinor,
        }.entries) {
      test(
        'parse ${item.key}',
        () => expect(Money.parse(item.key, Currency.uzs).minor, item.value),
      );
    }
    for (final text in [
      'NaN',
      '1e9',
      '1,500',
      '1.001',
      'Infinity',
      '90000000000001',
      '-90000000000001',
      '',
    ]) {
      test(
        'reject $text',
        () => expect(() => Money.parse(text, Currency.uzs), throwsA(anything)),
      );
    }
    for (final input in [
      (1, 2, 0),
      (3, 2, 2),
      (5, 2, 2),
      (7, 2, 4),
      (-1, 2, 0),
      (-3, 2, -2),
      (-5, 2, -2),
    ]) {
      test(
        'half-even $input',
        () => expect(
          roundRatio(BigInt.from(input.$1), BigInt.from(input.$2)),
          input.$3,
        ),
      );
    }
    test(
      'currency mismatch',
      () => expect(
        () => Money(1, Currency.usd) + Money(1, Currency.uzs),
        throwsArgumentError,
      ),
    );
    test(
      'conversion exact',
      () => expect(
        Money.parse(
          '123.45',
          Currency.usd,
        ).convert(Currency.uzs, DecimalRatio.parse('12842.75')).decimal,
        '1585437.49',
      ),
    );
    test(
      'ratio inverse',
      () => expect(
        Money(
          1280000,
          Currency.uzs,
        ).convert(Currency.usd, DecimalRatio.parse('12800').inverse).minor,
        100,
      ),
    );
    test(
      'zero rate forbidden',
      () => expect(
        () => Money(
          100,
          Currency.usd,
        ).convert(Currency.uzs, DecimalRatio.parse('0')),
        throwsArgumentError,
      ),
    );
    test(
      'overflow rejected',
      () => expect(
        () => Money(maxMinor, Currency.usd) + Money(1, Currency.usd),
        throwsRangeError,
      ),
    );
    test(
      'format groups and decimals',
      () => expect(Money(123456789, Currency.uzs).format(), '1 234 567.89 UZS'),
    );
  });
  group('Ledger integrity', () {
    const cash = LedgerAccount('cash', 'p', AccountKind.asset, Currency.uzs);
    const income = LedgerAccount(
      'income',
      'p',
      AccountKind.income,
      Currency.uzs,
    );
    const expense = LedgerAccount(
      'expense',
      'p',
      AccountKind.expense,
      Currency.uzs,
    );
    const debt = LedgerAccount(
      'debt',
      'p',
      AccountKind.liability,
      Currency.uzs,
    );
    const saving = LedgerAccount(
      'saving',
      'p',
      AccountKind.asset,
      Currency.uzs,
    );
    const engine = LedgerEngine();
    test('income balanced', () {
      final j = engine.pair(OperationKind.income, cash, income, 100, 100);
      expect(LedgerEngine.balance(j.entries, 'cash'), 100);
      expect(j.entries.fold(0, (s, e) => s + e.bookMinor), 0);
    });
    test('expense balanced', () {
      final j = engine.pair(OperationKind.expense, expense, cash, 50, 50);
      expect(LedgerEngine.balance(j.entries, 'cash'), -50);
    });
    test('borrow is liability, not income', () {
      final j = engine.pair(OperationKind.borrow, cash, debt, 100, 100);
      expect(LedgerEngine.netWorth(j.entries), 0);
      expect(j.entries.any((e) => e.account.kind == AccountKind.income), false);
    });
    test('saving does not create expense', () {
      final j = engine.transfer(
        source: cash,
        target: saving,
        sentMinor: 100,
        receivedMinor: 100,
        bookMinor: 100,
        sourceClearing: cash,
        targetClearing: saving,
        saving: true,
      );
      expect(
        j.entries.any((e) => e.account.kind == AccountKind.expense),
        false,
      );
      expect(LedgerEngine.netWorth(j.entries), 0);
    });
    test('fee is separate expense', () {
      final j = engine.transfer(
        source: cash,
        target: saving,
        sentMinor: 100,
        receivedMinor: 100,
        bookMinor: 100,
        sourceClearing: cash,
        targetClearing: saving,
        feeMinor: 5,
        feeBookMinor: 5,
        feeAccount: expense,
      );
      expect(LedgerEngine.balance(j.entries, 'cash'), -105);
      expect(j.entries.singleWhere((e) => e.account.id == 'expense').minor, 5);
    });
    test(
      'cross-profile rejected',
      () => expect(
        () => engine.pair(
          OperationKind.income,
          cash,
          const LedgerAccount('bad', 'other', AccountKind.income, Currency.uzs),
          1,
          1,
        ),
        throwsArgumentError,
      ),
    );
    test(
      'unbalanced rejected',
      () => expect(
        () => Journal('p', OperationKind.expense, [
          Posting(cash, -100, -100),
          Posting(expense, 99, 99),
        ]),
        throwsArgumentError,
      ),
    );
    test(
      'negative amount rejected',
      () => expect(
        () => engine.pair(OperationKind.expense, expense, cash, -1, 1),
        throwsArgumentError,
      ),
    );
    test(
      'zero amount rejected',
      () => expect(
        () => engine.pair(OperationKind.expense, expense, cash, 0, 0),
        throwsArgumentError,
      ),
    );
    test(
      'transfer to same wallet rejected',
      () => expect(
        () => engine.transfer(
          source: cash,
          target: cash,
          sentMinor: 1,
          receivedMinor: 1,
          bookMinor: 1,
          sourceClearing: cash,
          targetClearing: cash,
        ),
        throwsArgumentError,
      ),
    );
    test('principal and interest split', () {
      final j = engine.repayment(
        wallet: cash,
        debt: debt,
        interestExpense: expense,
        principalMinor: 100,
        interestMinor: 10,
        rate: DecimalRatio.one(),
        base: Currency.uzs,
        borrowed: true,
        outstandingMinor: 150,
      );
      expect(LedgerEngine.balance(j.entries, 'cash'), -110);
      expect(
        j.entries
            .singleWhere((e) => e.account.kind == AccountKind.expense)
            .minor,
        10,
      );
    });
    test(
      'debt overpayment rejected',
      () => expect(
        () => engine.repayment(
          wallet: cash,
          debt: debt,
          interestExpense: expense,
          principalMinor: 151,
          rate: DecimalRatio.one(),
          base: Currency.uzs,
          borrowed: true,
          outstandingMinor: 150,
        ),
        throwsArgumentError,
      ),
    );
    test('split rounding remainder balanced', () {
      const expense2 = LedgerAccount(
        'expense2',
        'p',
        AccountKind.expense,
        Currency.uzs,
      );
      final j = engine.splitExpense(
        cash,
        {expense: 1, expense2: 1},
        DecimalRatio.parse('0.5'),
        Currency.usd,
      );
      expect(j.entries.fold(0, (s, e) => s + e.bookMinor), 0);
      expect(j.entries.last.bookMinor, -1);
    });
    test('FX clearing balances each currency', () {
      const usd = LedgerAccount('usd', 'p', AccountKind.asset, Currency.usd);
      const usdFx = LedgerAccount(
        'usdFx',
        'p',
        AccountKind.equity,
        Currency.usd,
      );
      const uzsFx = LedgerAccount(
        'uzsFx',
        'p',
        AccountKind.equity,
        Currency.uzs,
      );
      final j = engine.transfer(
        source: usd,
        target: cash,
        sentMinor: 100,
        receivedMinor: 1280000,
        bookMinor: 1280000,
        sourceClearing: usdFx,
        targetClearing: uzsFx,
      );
      expect(
        j.entries
            .where((e) => e.account.currency.code == 'USD')
            .fold(0, (s, e) => s + e.minor),
        0,
      );
      expect(
        j.entries
            .where((e) => e.account.currency.code == 'UZS')
            .fold(0, (s, e) => s + e.minor),
        0,
      );
      expect(j.entries.fold(0, (s, e) => s + e.bookMinor), 0);
    });
  });
  group('Budgets and savings', () {
    test('inclusive final day', () {
      final r = const BudgetEngine().evaluate(
        limit: 1000,
        eligibleExpenses: 100,
        endInclusive: DateTime.utc(2026, 11, 29),
        today: DateTime.utc(2026, 11, 29),
      );
      expect(r.safeDaily, 900);
    });
    test(
      'expired budget safe limit zero',
      () => expect(
        const BudgetEngine()
            .evaluate(
              limit: 1000,
              eligibleExpenses: 100,
              endInclusive: DateTime.utc(2026, 11, 28),
              today: DateTime.utc(2026, 11, 29),
            )
            .safeDaily,
        0,
      ),
    );
    test('overbudget zero safe limit', () {
      final r = const BudgetEngine().evaluate(
        limit: 1000,
        eligibleExpenses: 1200,
        endInclusive: DateTime.utc(2026, 11, 30),
        today: DateTime.utc(2026, 11, 29),
      );
      expect(r.remaining, -200);
      expect(r.safeDaily, 0);
      expect(r.crossedThresholds, [80, 90, 100]);
    });
    test(
      'rollover',
      () => expect(
        const BudgetEngine()
            .evaluate(
              limit: 1000,
              carry: 200,
              eligibleExpenses: 100,
              endInclusive: DateTime.utc(2026, 11, 30),
              today: DateTime.utc(2026, 11, 29),
            )
            .remaining,
        1100,
      ),
    );
    test(
      'bad thresholds',
      () => expect(
        () => const BudgetEngine().evaluate(
          limit: 1,
          eligibleExpenses: 0,
          endInclusive: DateTime.utc(2026),
          today: DateTime.utc(2026),
          thresholds: [101],
        ),
        throwsArgumentError,
      ),
    );
    test('savings daily ceiling', () {
      final p = const SavingsEngine().plan(
        1000,
        0,
        DateTime.utc(2026, 11, 30),
        DateTime.utc(2026, 11, 28),
      );
      expect(p.daily, 334);
    });
    test(
      'no synthetic completion date',
      () => expect(
        const SavingsEngine().estimateCompletion(
          100,
          0,
          100,
          DateTime.utc(2026),
        ),
        isNull,
      ),
    );
    test(
      'completed goal',
      () => expect(
        const SavingsEngine()
            .plan(
              100,
              101,
              DateTime.utc(2026, 11, 1),
              DateTime.utc(2026, 11, 29),
            )
            .reached,
        true,
      ),
    );
    test(
      'partial debt',
      () => expect(const DebtEngine().remaining(1000, [200, 300]), 500),
    );
    test(
      'overpayment',
      () => expect(
        () => const DebtEngine().remaining(1000, [1001]),
        throwsArgumentError,
      ),
    );
  });
  group('Credit schedules', () {
    for (final method in LoanMethod.values) {
      for (final rate in ['0', '12', '36.5']) {
        test('$method $rate', () {
          final parts = const CreditEngine().schedule(
            principal: 1000000,
            months: 12,
            annualPercent: DecimalRatio.parse(rate),
            firstDue: DateTime.utc(2026, 1, 31),
            method: method,
          );
          expect(parts.length, 12);
          expect(parts.fold(0, (s, p) => s + p.principal), 1000000);
          expect(parts.every((p) => p.principal >= 0 && p.interest >= 0), true);
          expect(parts[1].due, DateTime.utc(2026, 2, 28));
          expect(parts[2].due, DateTime.utc(2026, 3, 31));
        });
      }
    }
    test(
      'known annuity amount',
      () => expect(
        const CreditEngine()
            .schedule(
              principal: 1000000,
              months: 12,
              annualPercent: DecimalRatio.parse('12'),
              firstDue: DateTime.utc(2026),
            )
            .first
            .total,
        88849,
      ),
    );
    test(
      '0 percent total',
      () => expect(
        const CreditEngine()
            .schedule(
              principal: 1200000,
              months: 12,
              annualPercent: DecimalRatio.parse('0'),
              firstDue: DateTime.utc(2026),
            )
            .every((p) => p.total == 100000),
        true,
      ),
    );
    test(
      'down payment excluded from financing',
      () => expect(
        const CreditEngine()
            .schedule(
              principal: 10000,
              downPayment: 1000,
              months: 3,
              annualPercent: DecimalRatio.parse('0'),
              firstDue: DateTime.utc(2026),
            )
            .fold(0, (s, p) => s + p.principal),
        9000,
      ),
    );
    test(
      'full prepayment closes loan',
      () => expect(
        const CreditEngine().rescheduleAfterPrepayment(
          outstanding: 1000,
          prepayment: 1000,
          remainingMonths: 10,
          annualPercent: DecimalRatio.parse('12'),
          nextDue: DateTime.utc(2026),
        ),
        isEmpty,
      ),
    );
    for (final months in [0, -1, 601]) {
      test(
        'reject term $months',
        () => expect(
          () => const CreditEngine().schedule(
            principal: 1000,
            months: months,
            annualPercent: DecimalRatio.parse('12'),
            firstDue: DateTime.utc(2026),
          ),
          throwsArgumentError,
        ),
      );
    }
  });
  group('Calendar recurrence', () {
    test('month anchor preserved', () {
      final r = RecurringRule(
        id: 'r',
        start: DateTime.utc(2024, 1, 31),
        frequency: Frequency.monthly,
      );
      final list = const RecurringEngine().due(r, DateTime.utc(2024, 3, 31));
      expect(list.map((o) => o.date.day), [31, 29, 31]);
    });
    test('leap year anchor restored', () {
      final r = RecurringRule(
        id: 'r',
        start: DateTime.utc(2024, 2, 29),
        frequency: Frequency.yearly,
      );
      final list = const RecurringEngine().due(r, DateTime.utc(2028, 2, 29));
      expect(list.map((o) => o.date.day), [29, 28, 28, 28, 29]);
    });
    test('idempotent occurrence', () {
      final r = RecurringRule(
        id: 'r',
        start: DateTime.utc(2026, 11, 1),
        frequency: Frequency.daily,
      );
      final first = const RecurringEngine().due(r, DateTime.utc(2026, 11, 29));
      expect(
        const RecurringEngine().due(
          r,
          DateTime.utc(2026, 11, 29),
          existing: first.map((o) => o.id).toSet(),
        ),
        isEmpty,
      );
    });
    test(
      'pause generates nothing',
      () => expect(
        const RecurringEngine().due(
          RecurringRule(
            id: 'r',
            start: DateTime.utc(2026),
            frequency: Frequency.daily,
            paused: true,
          ),
          DateTime.utc(2026, 11),
        ),
        isEmpty,
      ),
    );
    test(
      'future rule generates nothing',
      () => expect(
        const RecurringEngine().due(
          RecurringRule(
            id: 'r',
            start: DateTime.utc(2027),
            frequency: Frequency.daily,
          ),
          DateTime.utc(2026),
        ),
        isEmpty,
      ),
    );
    test(
      'end date inclusive',
      () => expect(
        const RecurringEngine()
            .due(
              RecurringRule(
                id: 'r',
                start: DateTime.utc(2026, 1, 1),
                end: DateTime.utc(2026, 1, 2),
                frequency: Frequency.daily,
              ),
              DateTime.utc(2026, 2),
            )
            .length,
        2,
      ),
    );
    test(
      'invalid interval',
      () => expect(
        () => RecurringRule(
          id: 'r',
          start: DateTime.utc(2026),
          frequency: Frequency.daily,
          interval: 0,
        ),
        throwsArgumentError,
      ),
    );
  });
  group('Parser without models', () {
    final today = DateTime.utc(2026, 11, 29);
    for (final example
        in <String, int>{
          'Benzin 150 ming': 15000000,
          'ovqat 45 ming': 4500000,
          'taxi 50k': 5000000,
          'salary 1.5 mln': 150000000,
          'Бензин 150 минг': 15000000,
          'маош 2 миллион': 200000000,
          'lunch 12.50 USD': 1250,
          'еда 500 RUB': 50000,
          'gift 1 milliard': 100000000000,
        }.entries) {
      test(
        example.key,
        () => expect(
          const SmartParserEngine()
              .parse(example.key, today: today)
              .single
              .amount
              ?.minor,
          example.value,
        ),
      );
    }
    test('three transactions', () {
      final list = const SmartParserEngine().parse(
        'Benzin 150 ming, ovqat 45 ming, taksi 20 ming',
        today: today,
      );
      expect(list.length, 3);
      expect(list.map((r) => r.category.categoryId), [
        'transport',
        'food',
        'transport',
      ]);
    });
    test(
      'yesterday',
      () => expect(
        const SmartParserEngine()
            .parse('kecha ovqat 50 ming', today: today)
            .single
            .date,
        DateTime.utc(2026, 11, 28),
      ),
    );
    test(
      'English income',
      () => expect(
        const SmartParserEngine()
            .parse('salary 500 USD', today: today)
            .single
            .kind,
        'income',
      ),
    );
    for (final raw in [
      'ovqat 1,500',
      'ovqat',
      'ovqat 100 va 200',
      'ovqat -50',
      'ovqat 0',
      'ovqat 2026-02-30 50',
    ]) {
      test(
        'uncertain $raw',
        () => expect(
          const SmartParserEngine()
              .parse(raw, today: today)
              .single
              .requiresCorrection,
          true,
        ),
      );
    }
    test(
      'personal rule priority',
      () => expect(
        const CategoryEngine(
          userRules: [CategoryRule('benzin', 'custom')],
        ).classify('benzin').categoryId,
        'custom',
      ),
    );
    test(
      'fuzzy match requires review',
      () => expect(const CategoryEngine().classify('benzim').uncertain, true),
    );
    test(
      'conflicting custom rules',
      () => expect(
        const CategoryEngine(
          userRules: [CategoryRule('x', 'a'), CategoryRule('x', 'b')],
        ).classify('x').categoryId,
        isNull,
      ),
    );
  });
  group('Analytics with evidence', () {
    test(
      'insufficient history yields no forecast',
      () => expect(
        const FinanceEngine().forecast(
          [],
          balance: 100,
          today: DateTime.utc(2026, 11, 29),
          trackingSince: DateTime.utc(2026, 11, 1),
        ),
        isNull,
      ),
    );
    test(
      'no fake health score',
      () => expect(
        const FinanceEngine().healthScore(
          observedDays: 30,
          income: 100,
          expense: 50,
          liquidAssets: 100,
          overdueCount: 0,
        ),
        isNull,
      ),
    );
    test(
      'IQR detects outlier',
      () => expect(
        const FinanceEngine().anomalies([10, 10, 11, 10, 12, 11, 10, 100]),
        [100],
      ),
    );
    test(
      'regression',
      () =>
          expect(const FinanceEngine().linearForecast([10, 20, 30, 40], 1), 50),
    );
    test('downsample keeps boundaries', () {
      final r = const FinanceEngine().downsample(
        List.generate(1000, (i) => i),
        30,
      );
      expect(r.length, 30);
      expect(r.first, 0);
      expect(r.last, 999);
    });
  });
  group('CSV and imports', () {
    test('quoted fields roundtrip', () {
      const csv = CsvCodec();
      final rows = [
        ['a', 'b,c', 'a"b', 'a\nb'],
      ];
      expect(csv.decode(csv.encode(rows)), rows);
    });
    test(
      'reject malformed csv',
      () => expect(
        () => const CsvCodec().decode('"not closed'),
        throwsFormatException,
      ),
    );
    test(
      'formula injection escaped',
      () => expect(
        const CsvCodec().encode([
          ['=cmd()'],
        ]),
        "'=cmd()",
      ),
    );
    test('duplicate preview', () {
      final rows = const ImportEngine().preview(
        [
          ['2026-11-29', 'food', '1', 'expense'],
          ['2026-11-29', 'food', '1', 'expense'],
        ],
        {'date': 0, 'title': 1, 'amount': 2, 'kind': 3},
        Currency.uzs,
      );
      expect(rows.first.valid, true);
      expect(rows.last.duplicate, true);
    });
    test(
      'bad date rejected',
      () => expect(
        const ImportEngine()
            .preview(
              [
                ['2026-02-30', 'food', '1', 'expense'],
              ],
              {'date': 0, 'title': 1, 'amount': 2, 'kind': 3},
              Currency.uzs,
            )
            .single
            .valid,
        false,
      ),
    );
  });
}
