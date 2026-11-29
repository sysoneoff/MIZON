import 'dart:convert';
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizon/core/database/repository.dart';
import 'test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MizonRepository repo;
  late String wallet, food, salary;
  final now = DateTime.now();
  setUp(() async {
    repo = await testRepository();
    wallet = (await repo.wallets()).single['id'] as String;
    food = await repo.categoryId('food');
    salary = await repo.categoryId('salary', type: 'income');
  });
  tearDown(() => cleanRepository(repo));
  TransactionInput expense(
    int value, {
    DateTime? date,
    String title = 'Expense',
    String? member,
  }) => TransactionInput(
    kind: 'expense',
    title: title,
    walletId: wallet,
    categoryId: food,
    amountMinor: value,
    date: date ?? now,
    memberId: member,
  );
  test(
    'analytics aggregate source, wallet, essential expenses and the largest entry',
    () async {
      await repo.saveTransaction(
        TransactionInput(
          kind: 'income',
          title: 'Pay',
          walletId: wallet,
          categoryId: salary,
          amountMinor: 1000,
          date: now,
        ),
      );
      await repo.saveTransaction(expense(300, title: 'Groceries'));
      await repo.saveTransaction(expense(100, title: 'Lunch'));
      final extra = await repo.extendedAnalytics(now, now);
      expect((extra['sources'] as List).single['amount'], 1000);
      expect((extra['wallets'] as List).single['amount'], 400);
      expect((extra['largest'] as List).first['title'], 'Groceries');
      expect(
        number(extra, 'essential') +
            number(extra, 'optional') +
            number(extra, 'unclassified'),
        400,
      );
    },
  );
  test(
    'repeated expenses are suggestions and never create transactions',
    () async {
      for (final days in [14, 7, 0]) {
        await repo.saveTransaction(
          expense(
            100,
            date: now.subtract(Duration(days: days)),
            title: 'Internet',
          ),
        );
      }
      final before = (await repo.transactions()).length,
          extra = await repo.extendedAnalytics(now, now);
      expect(
        (extra['repeated'] as List).cast<RepeatedExpense>().single.count,
        3,
      );
      expect((await repo.transactions()).length, before);
    },
  );
  test(
    'health score requires both observed history and active records',
    () async {
      await repo.db.run('UPDATE profiles SET created_at=? WHERE id=?', [
        now.subtract(const Duration(days: 100)).millisecondsSinceEpoch,
        repo.scope,
      ]);
      await repo.saveTransaction(
        TransactionInput(
          kind: 'income',
          title: 'Only one day',
          walletId: wallet,
          categoryId: salary,
          amountMinor: 1000,
          date: now,
        ),
      );
      expect(await repo.financialHealth(), isNull);
      for (var i = 1; i <= 30; i++) {
        await repo.saveTransaction(
          TransactionInput(
            kind: 'income',
            title: 'Tracked income $i',
            walletId: wallet,
            categoryId: salary,
            amountMinor: 1000,
            date: now.subtract(Duration(days: i)),
          ),
        );
      }
      expect(await repo.financialHealth(), 100);
    },
  );
  test(
    'debt overview separates borrowings and receivables without changing net worth',
    () async {
      await repo.createDebt(
        name: 'Borrow',
        person: 'A',
        direction: 'borrow',
        walletId: wallet,
        principal: 1000,
        start: now,
        due: now.add(const Duration(days: 5)),
      );
      await repo.createDebt(
        name: 'Lend',
        person: 'B',
        direction: 'lend',
        walletId: wallet,
        principal: 400,
        start: now,
        due: now.add(const Duration(days: 5)),
      );
      expect(await repo.debtOverview(), {'borrowed': 1000, 'lent': 400});
      expect(await repo.netWorth(), 100000000);
    },
  );
  test(
    'member limit warning is exact and saving remains possible after explicit UI consent',
    () async {
      final member = await repo.addRecord('profile_members', {
        'name': 'A',
        'limit_minor': 500,
      });
      final input = expense(600, member: member);
      final warnings = await repo.memberLimitWarnings(input);
      expect(warnings.single['projected'], 600);
      expect(warnings.single['limit_minor'], 500);
      await repo.saveTransaction(input);
      expect(await repo.memberSpent(member, now, now), 600);
    },
  );
  test(
    'initial savings are equity, and do not create expense or income',
    () async {
      final id = await repo.createGoal(
            'Reserve',
            10000,
            now.add(const Duration(days: 30)),
            openingMinor: 5000,
          ),
          goal = (await repo.records(
            'savings_goals',
          )).singleWhere((r) => r['id'] == id);
      expect(await repo.goalBalance(goal), 5000);
      expect(await repo.totalBalance(), 100005000);
      final totals = await repo.totals(now, now);
      expect(totals['expense'], 0);
      expect(totals['income'], 0);
    },
  );
  test(
    'subscription totals do not mix week, month, year or currency units',
    () async {
      for (final item in [
        ('weekly', 100),
        ('monthly', 200),
        ('monthly', 300),
      ]) {
        await repo.addRecord('subscriptions', {
          'name': newId(),
          'amount_minor': item.$2,
          'wallet_id': wallet,
          'category_id': food,
          'frequency': item.$1,
          'next_date': isoDay(now),
        });
      }
      final totals = await repo.subscriptionTotals();
      expect(
        totals.singleWhere((r) => r['frequency'] == 'monthly')['amount'],
        500,
      );
      expect(
        totals.singleWhere((r) => r['frequency'] == 'weekly')['amount'],
        100,
      );
    },
  );
  test(
    'same subscription bill cannot be posted twice from a stale form',
    () async {
      await repo.addRecord('subscriptions', {
        'name': 'Bill',
        'amount_minor': 100,
        'wallet_id': wallet,
        'category_id': food,
        'frequency': 'monthly',
        'next_date': isoDay(now.add(const Duration(days: 7))),
      });
      final row = (await repo.records('subscriptions')).single;
      await repo.paySubscription(row);
      await expectLater(repo.paySubscription(row), throwsStateError);
      expect((await repo.totals(now, now))['expense'], 100);
    },
  );
  test(
    'future debt and future repayment are rejected without partial records',
    () async {
      await expectLater(
        repo.createDebt(
          name: 'Future',
          person: 'A',
          direction: 'borrow',
          walletId: wallet,
          principal: 100,
          start: now.add(const Duration(days: 3)),
          due: now.add(const Duration(days: 7)),
        ),
        throwsArgumentError,
      );
      expect(await repo.records('debts'), isEmpty);
      final id = await repo.createDebt(
            name: 'Now',
            person: 'A',
            direction: 'borrow',
            walletId: wallet,
            principal: 100,
            start: now,
            due: now.add(const Duration(days: 7)),
          ),
          debt = (await repo.records(
            'debts',
          )).singleWhere((r) => r['id'] == id);
      await expectLater(
        repo.payDebt(debt, 50, 0, now.add(const Duration(days: 1))),
        throwsArgumentError,
      );
      expect(await repo.debtRemaining(debt), 100);
    },
  );
  test(
    'failed auto occurrence retries after a missing rate is entered',
    () async {
      final usd = await repo.createWallet(
            name: 'USD',
            code: 'USD',
            type: 'cash',
          ),
          input = TransactionInput(
            kind: 'expense',
            title: 'USD bill',
            walletId: usd,
            categoryId: food,
            amountMinor: 100,
            date: now,
          );
      await repo.addRecord('recurring_rules', {
        'name': 'USD bill',
        'frequency': 'daily',
        'interval': 1,
        'start_date': isoDay(now),
        'end_date': isoDay(now),
        'auto_post': 1,
        'data_json': jsonEncode(input.toJson()),
      });
      await repo.catchUp();
      expect(
        (await repo.records('recurring_occurrences')).single['status'],
        'failed',
      );
      await repo.addRate('USD', 'UZS', '12800', now);
      await repo.catchUp();
      await repo.catchUp();
      expect(
        (await repo.records('recurring_occurrences')).single['status'],
        'posted',
      );
      expect((await repo.transactions(query: 'USD bill')).length, 1);
    },
  );
  test('a later time today stays pending under automatic recurrence', () async {
    final later = DateTime.now().add(const Duration(minutes: 10));
    if (isoDay(later) != isoDay(DateTime.now())) return;
    await expectLater(
      repo.saveTransaction(expense(100, date: later)),
      throwsArgumentError,
    );
    final input = expense(100, date: later);
    await repo.addRecord('recurring_rules', {
      'name': 'Later',
      'frequency': 'daily',
      'interval': 1,
      'start_date': isoDay(later),
      'end_date': isoDay(later),
      'auto_post': 1,
      'data_json': jsonEncode(input.toJson()),
    });
    await repo.catchUp();
    expect(
      (await repo.records('recurring_occurrences')).single['status'],
      'pending',
    );
    expect((await repo.totals(now, now))['expense'], 0);
  });
  test(
    'journal revisions expose the full preserved chain from either end',
    () async {
      final old = await repo.saveTransaction(expense(100)),
          newId = await repo.saveTransaction(
            TransactionInput(
              kind: 'expense',
              title: 'Revised',
              walletId: wallet,
              categoryId: food,
              amountMinor: 200,
              date: now,
              replacesId: old,
            ),
          );
      expect((await repo.transactionHistory(old)).map((r) => r['id']).toSet(), {
        old,
        newId,
      });
      expect((await repo.transactionHistory(newId)).length, 2);
    },
  );
  test(
    'failed atomic import-like batch emits no change and rolls back every entry',
    () async {
      final before = repo.revision;
      await expectLater(
        repo.atomic(() async {
          await repo.saveTransaction(expense(100));
          await repo.saveTransaction(expense(200, title: 'Second'));
          throw StateError('Abort batch');
        }),
        throwsStateError,
      );
      expect(repo.revision, before);
      expect((await repo.totals(now, now))['expense'], 0);
      await repo.db.integrity();
    },
  );
  test(
    'successful batch emits once after both ledger entries are committed',
    () async {
      final before = repo.revision;
      await repo.atomic(() async {
        await repo.saveTransaction(expense(100));
        await repo.saveTransaction(expense(200, title: 'Second'));
        await repo.refreshAchievements();
      });
      expect(repo.revision, before + 1);
      expect((await repo.totals(now, now))['expense'], 300);
      await repo.db.integrity();
    },
  );
  test(
    'only confirmed days without positive expense entries count as no-spend days',
    () async {
      expect(number(await repo.habitSummary(), 'noExpenseDays'), 0);
      await repo.checkIn(now);
      expect(number(await repo.habitSummary(), 'noExpenseDays'), 1);
      await repo.saveTransaction(expense(100));
      expect(number(await repo.habitSummary(), 'noExpenseDays'), 0);
      await expectLater(
        repo.checkIn(now.add(const Duration(days: 1))),
        throwsArgumentError,
      );
    },
  );
  test('monetary storage rejects out-of-range integer fields', () async {
    await expectLater(
      repo.db.run(
        "INSERT INTO budgets(id,profile_id,name,limit_minor,start_date,end_date,period) VALUES(?,?,'Overflow',?,?,?,'daily')",
        [newId(), repo.scope, maxMinor + 1, isoDay(now), isoDay(now)],
      ),
      throwsA(anything),
    );
  });
  test('cash flow and ratios use deterministic engine values', () {
    const engine = FinanceEngine();
    expect(engine.cashFlow(1000, 700), 300);
    expect(engine.retainedIncomePercent(1000, 700), 30);
    expect(engine.retainedIncomePercent(0, 700), isNull);
    expect(() => engine.cashFlow(maxMinor, -maxMinor), throwsRangeError);
    expect(const DebtEngine().paymentTotal(100, 20, fee: 5), 125);
    expect(() => const DebtEngine().paymentTotal(100, -1), throwsArgumentError);
  });
  test(
    'local category icon suggestions use dictionary and safe fallback',
    () async {
      expect(await repo.suggestedCategoryIcon('Taksi'), 'transport');
      expect(await repo.suggestedCategoryIcon('foo'), 'other');
    },
  );
  test('personal records are computed from actual posted activity', () async {
    await repo.saveTransaction(
      TransactionInput(
        kind: 'income',
        title: 'Record income',
        walletId: wallet,
        categoryId: salary,
        amountMinor: 12345,
        date: now,
      ),
    );
    final goalId = await repo.createGoal(
          'Record goal',
          10000,
          now.add(const Duration(days: 30)),
          openingMinor: 5000,
        ),
        goal = (await repo.records(
          'savings_goals',
        )).singleWhere((r) => r['id'] == goalId);
    await repo.contribute(goal, wallet, 1000);
    await repo.checkIn(now);
    await repo.checkIn(now.subtract(const Duration(days: 1)));
    final records = await repo.financialRecords();
    expect(records['bestMonthIncome'], 12345);
    expect(records['peakSavings'], 6000);
    expect(records['largestContribution'], 1000);
    expect(records['longestCheckInStreak'], 2);
  });
}
