import 'dart:convert';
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
    wallet = (await repo.wallets()).first['id'] as String;
    food = await repo.categoryId('food');
    salary = await repo.categoryId('salary', type: 'income');
  });
  tearDown(() async => cleanRepository(repo));
  TransactionInput expense(int amount, {String title = 'Lunch', String? id}) =>
      TransactionInput(
        kind: 'expense',
        title: title,
        walletId: wallet,
        categoryId: food,
        amountMinor: amount,
        date: now,
        replacesId: id,
      );
  test('SQLCipher is really loaded and enforces integrity', () async {
    expect(
      (await repo.db.rows('PRAGMA cipher_version')).single.values.first,
      isNotEmpty,
    );
    await repo.db.integrity();
  });
  test('opening balance is not income', () async {
    final totals = await repo.totals(DateTime(1900), DateTime(2200));
    expect(totals['income'], 0);
    expect(await repo.totalBalance(), 100000000);
  });
  test('expense updates ledger and summaries atomically', () async {
    await repo.saveTransaction(expense(150000));
    expect((await repo.wallets()).first['balance'], 99850000);
    expect((await repo.totals(now, now))['expense'], 150000);
    await repo.db.integrity();
  });
  test('income and refund are distinct', () async {
    await repo.saveTransaction(
      TransactionInput(
        kind: 'income',
        title: 'Salary',
        walletId: wallet,
        categoryId: salary,
        amountMinor: 100000,
        date: now,
      ),
    );
    await repo.saveTransaction(expense(20000));
    await repo.saveTransaction(
      TransactionInput(
        kind: 'refund',
        title: 'Returned',
        walletId: wallet,
        categoryId: food,
        amountMinor: 5000,
        date: now,
      ),
    );
    final totals = await repo.totals(now, now);
    expect(totals['income'], 100000);
    expect(totals['expense'], 15000);
  });
  test('same-currency transfer only fee affects expense', () async {
    final target = await repo.createWallet(
      name: 'Card',
      code: 'UZS',
      type: 'card',
    );
    await repo.saveTransaction(
      TransactionInput(
        kind: 'transfer',
        title: 'Move',
        walletId: wallet,
        targetWalletId: target,
        amountMinor: 10000,
        feeMinor: 200,
        date: now,
      ),
    );
    expect(await repo.totalBalance(), 99999800);
    final totals = await repo.totals(now, now);
    expect(totals['income'], 0);
    expect(totals['expense'], 200);
  });
  test('missing rate never defaults to 1', () async {
    final target = await repo.createWallet(
      name: 'USD',
      code: 'USD',
      type: 'card',
    );
    await expectLater(
      repo.saveTransaction(
        TransactionInput(
          kind: 'transfer',
          title: 'FX',
          walletId: wallet,
          targetWalletId: target,
          amountMinor: 1280000,
          receivedMinor: 100,
          date: now,
        ),
      ),
      throwsA(isA<MissingRate>()),
    );
    expect((await repo.transactions()).length, 1);
  });
  test('FX snapshots survive a later rate update', () async {
    await repo.addRate('USD', 'UZS', '12800', now);
    final target = await repo.createWallet(
      name: 'USD',
      code: 'USD',
      type: 'card',
    );
    final tx = await repo.saveTransaction(
      TransactionInput(
        kind: 'transfer',
        title: 'FX',
        walletId: wallet,
        targetWalletId: target,
        amountMinor: 1280000,
        receivedMinor: 100,
        date: now,
      ),
    );
    final before = await repo.db.rows(
      'SELECT * FROM ledger_entries WHERE transaction_id=? ORDER BY id',
      [tx],
    );
    await repo.addRate('USD', 'UZS', '13000', now);
    final after = await repo.db.rows(
      'SELECT * FROM ledger_entries WHERE transaction_id=? ORDER BY id',
      [tx],
    );
    expect(jsonEncode(after), jsonEncode(before));
    await repo.db.integrity();
    expect((await repo.totals(now, now))['expense'], 0);
  });
  test('negative balance adjustments are equity, not expense', () async {
    await repo.saveTransaction(
      TransactionInput(
        kind: 'adjustment',
        title: 'Reconcile',
        walletId: wallet,
        amountMinor: -1000,
        date: now,
      ),
    );
    expect(await repo.totalBalance(), 99999000);
    expect((await repo.totals(now, now))['expense'], 0);
  });
  test('cancel and restore change actual ledger totals', () async {
    final tx = await repo.saveTransaction(expense(100));
    await repo.setTransactionStatus([tx], restore: false);
    expect((await repo.totals(now, now))['expense'], 0);
    await repo.setTransactionStatus([tx], restore: true);
    expect((await repo.totals(now, now))['expense'], 100);
  });
  test(
    'financial revision is immutable and replaces previous totals',
    () async {
      final old = await repo.saveTransaction(expense(100));
      final next = await repo.saveTransaction(expense(200, id: old));
      expect((await repo.totals(now, now))['expense'], 200);
      expect(
        (await repo.db.rows('SELECT status FROM transactions WHERE id=?', [
          old,
        ])).single['status'],
        'superseded',
      );
      expect(
        (await repo.db.rows('SELECT replaces_id FROM transactions WHERE id=?', [
          next,
        ])).single['replaces_id'],
        old,
      );
    },
  );
  test('posted entries cannot be edited even by direct SQL', () async {
    final id = await repo.saveTransaction(expense(100));
    await expectLater(
      repo.db.run(
        'UPDATE ledger_entries SET minor=minor+1 WHERE transaction_id=?',
        [id],
      ),
      throwsA(anything),
    );
    await repo.db.integrity();
  });
  test('direct insert of posted transaction is forbidden', () async {
    await expectLater(
      repo.db.insert('transactions', {
        'id': 'bad',
        'profile_id': repo.scope,
        'kind': 'expense',
        'status': 'posted',
        'title': 'bad',
        'happened_at': 0,
        'created_at': 0,
        'local_date': '2026-01-01',
      }),
      throwsA(anything),
    );
  });
  test('failed split leaves no partial transaction', () async {
    final count = (await repo.transactions()).length;
    await expectLater(
      repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Split',
          walletId: wallet,
          amountMinor: 100,
          date: now,
          splits: {food: 99},
        ),
      ),
      throwsArgumentError,
    );
    expect((await repo.transactions()).length, count);
    await repo.db.integrity();
  });
  test('duplicate requires explicit override', () async {
    await repo.saveTransaction(expense(100));
    await expectLater(repo.saveTransaction(expense(100)), throwsStateError);
    await repo.saveTransaction(expense(100), allowDuplicate: true);
    expect((await repo.totals(now, now))['expense'], 200);
  });
  test('cross-profile wallet rejected', () async {
    await repo.createProfile(
      name: 'Other',
      type: 'family',
      baseCode: 'UZS',
      walletName: 'Other cash',
    );
    await expectLater(repo.saveTransaction(expense(100)), throwsA(anything));
    expect((await repo.totals(now, now))['expense'], 0);
  });
  test('foreign key rejects cross-profile category', () async {
    final other = await repo.createProfile(
      name: 'Other',
      type: 'family',
      baseCode: 'UZS',
      walletName: 'Other cash',
    );
    final otherWallet = (await repo.wallets()).single['id'] as String;
    expect(other, repo.scope);
    await expectLater(
      repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Bad category',
          walletId: otherWallet,
          categoryId: food,
          amountMinor: 1,
          date: now,
        ),
      ),
      throwsArgumentError,
    );
  });
  test(
    'goal contributions are transfers and withdrawals preserve totals',
    () async {
      final id = await repo.createGoal(
        'Reserve',
        10000,
        now.add(const Duration(days: 30)),
      );
      final goal = (await repo.records(
        'savings_goals',
      )).singleWhere((r) => r['id'] == id);
      await repo.contribute(goal, wallet, 1000);
      expect(await repo.goalBalance(goal), 1000);
      expect((await repo.totals(now, now))['expense'], 0);
      expect(await repo.totalBalance(), 100000000);
      await repo.contribute(goal, wallet, 500, withdraw: true);
      expect(await repo.goalBalance(goal), 500);
    },
  );
  test(
    'borrowed principal and partial repayment never inflate income or expense',
    () async {
      final id = await repo.createDebt(
        name: 'Loan from friend',
        person: 'Friend',
        direction: 'borrow',
        walletId: wallet,
        principal: 10000,
        start: now,
        due: now.add(const Duration(days: 30)),
      );
      final debt = (await repo.records(
        'debts',
      )).singleWhere((r) => r['id'] == id);
      await repo.payDebt(debt, 3000, 100, now);
      expect(await repo.debtRemaining(debt), 7000);
      final totals = await repo.totals(now, now);
      expect(totals['income'], 0);
      expect(totals['expense'], 100);
    },
  );
  test('lending and collection classify interest as income', () async {
    final id = await repo.createDebt(
      name: 'Lent',
      person: 'Friend',
      direction: 'lend',
      walletId: wallet,
      principal: 10000,
      start: now,
      due: now.add(const Duration(days: 30)),
    );
    final debt = (await repo.records(
      'debts',
    )).singleWhere((r) => r['id'] == id);
    await repo.payDebt(debt, 10000, 100, now);
    expect(await repo.debtRemaining(debt), 0);
    expect((await repo.totals(now, now))['income'], 100);
  });
  test('loan installment idempotency', () async {
    final id = await repo.createLoan(
      name: 'Credit',
      walletId: wallet,
      principal: 10000,
      annualRate: '12',
      months: 12,
      firstDue: now,
    );
    final loan = (await repo.records(
          'loans',
        )).singleWhere((r) => r['id'] == id),
        part = (await repo.loanSchedule(id)).first;
    await repo.payInstallment(loan, part);
    await expectLater(repo.payInstallment(loan, part), throwsStateError);
    expect(
      await repo.loanRemaining(loan),
      10000 - number(part, 'principal_minor'),
    );
  });
  test('early payoff closes principal and removes future estimates', () async {
    final id = await repo.createLoan(
      name: 'Credit',
      walletId: wallet,
      principal: 10000,
      annualRate: '12',
      months: 12,
      firstDue: now,
    );
    final loan = (await repo.records(
      'loans',
    )).singleWhere((r) => r['id'] == id);
    await repo.prepayLoan(loan, 10000);
    expect(await repo.loanRemaining(loan), 0);
    expect(
      (await repo.loanSchedule(
        id,
      )).where((s) => s['transaction_status'] != 'posted'),
      isEmpty,
    );
    expect((await repo.totals(now, now))['expense'], 0);
  });
  test(
    'recurrence catch-up stays pending until confirmed and cannot double post',
    () async {
      final id = await repo.addRecord('recurring_rules', {
        'name': 'Rent',
        'frequency': 'monthly',
        'interval': 1,
        'start_date': isoDay(now),
        'auto_post': 0,
        'data_json': jsonEncode(expense(100).toJson()),
      });
      await repo.catchUp();
      await repo.catchUp();
      final occurrences = (await repo.records(
        'recurring_occurrences',
      )).where((o) => o['rule_id'] == id).toList();
      expect(occurrences.length, 1);
      expect((await repo.totals(now, now))['expense'], 0);
      await repo.postOccurrence(occurrences.single['id'] as String);
      await repo.postOccurrence(occurrences.single['id'] as String);
      expect((await repo.totals(now, now))['expense'], 100);
    },
  );
  test('100-row keyset pagination has no repeats', () async {
    for (var i = 0; i < 100; i++) {
      await repo.saveTransaction(expense(i + 1, title: 'Row $i'));
    }
    final first = await repo.transactions(limit: 60),
        second = await repo.transactions(
          limit: 60,
          cursorId: first.last['id'] as String,
          cursorTime: number(first.last, 'happened_at'),
        );
    expect(
      {...first.map((r) => r['id']), ...second.map((r) => r['id'])}.length,
      101,
    );
  });
  test('summary cache can be rebuilt from ledger', () async {
    await repo.saveTransaction(expense(100));
    await repo.db.run('DELETE FROM daily_summaries');
    await repo.db.run('DELETE FROM monthly_summaries');
    await repo.rebuildSummaries();
    expect((await repo.totals(now, now))['expense'], 100);
  });
  test('scoped tags and search use bound SQL values', () async {
    await repo.saveTransaction(
      TransactionInput(
        kind: 'expense',
        title: "Kid's 50%",
        walletId: wallet,
        categoryId: food,
        amountMinor: 100,
        date: now,
        tags: ['family'],
      ),
    );
    expect((await repo.transactions(query: '50%', tag: 'family')).length, 1);
    expect((await repo.transactions(query: "' OR 1=1 --")), isEmpty);
  });
  test(
    'cross-currency display uses source amount and source currency',
    () async {
      await repo.addRate('USD', 'UZS', '12800', now);
      final usd = await repo.createWallet(
        name: 'Dollar',
        code: 'USD',
        type: 'cash',
        openingMinor: 10000,
      );
      await repo.saveTransaction(
        TransactionInput(
          kind: 'transfer',
          title: 'Source display',
          walletId: usd,
          targetWalletId: wallet,
          amountMinor: 100,
          receivedMinor: 1280000,
          date: now,
        ),
      );
      final tx = (await repo.transactions(query: 'Source display')).single;
      expect(tx['amount_minor'], 100);
      expect(tx['currency_code'], 'USD');
    },
  );
  test(
    'foreign asset book value reaches zero after disposal at a changed rate',
    () async {
      await repo.addRate('USD', 'UZS', '12800', now);
      final usd = await repo.createWallet(
        name: 'Dollar',
        code: 'USD',
        type: 'cash',
        openingMinor: 10000,
      );
      await repo.addRate('USD', 'UZS', '13000', now);
      await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'All dollars spent',
          walletId: usd,
          categoryId: food,
          amountMinor: 10000,
          date: now,
        ),
      );
      final w = (await repo.wallets()).singleWhere((r) => r['id'] == usd),
          cache = (await repo.db.rows(
            'SELECT * FROM account_balances WHERE account_id=?',
            [w['account_id']],
          )).single;
      expect(cache['minor'], 0);
      expect(cache['book_minor'], 0);
      await repo.db.integrity();
    },
  );
  test(
    'cached balances are reconstructible from the immutable ledger',
    () async {
      await repo.db.run('UPDATE account_balances SET minor=minor+1');
      await expectLater(repo.db.integrity(), throwsStateError);
      await repo.rebuildSummaries();
      await repo.db.integrity();
      expect(await repo.totalBalance(), 100000000);
    },
  );
  test(
    'debt origin cannot be cancelled while dependent principal payments remain',
    () async {
      final id = await repo.createDebt(
        name: 'Borrow',
        person: 'Friend',
        direction: 'borrow',
        walletId: wallet,
        principal: 10000,
        start: now,
        due: now.add(const Duration(days: 30)),
      );
      final debt = (await repo.records(
        'debts',
      )).singleWhere((d) => d['id'] == id);
      await repo.payDebt(debt, 3000, 0, now);
      await expectLater(
        repo.setTransactionStatus([
          debt['transaction_id'] as String,
        ], restore: false),
        throwsStateError,
      );
      expect(await repo.debtRemaining(debt), 7000);
      await repo.db.integrity();
    },
  );
  test('merged category history and filters resolve to the target', () async {
    final transport = await repo.categoryId('transport');
    await repo.saveTransaction(expense(100));
    await repo.mergeCategories(food, transport);
    final stats = await repo.categoryStats(now, now);
    expect(stats.single['id'], transport);
    expect(stats.single['amount'], 100);
    expect((await repo.transactions(categoryId: transport)).length, 1);
    expect(await repo.categoryId('food'), transport);
  });
  test(
    'future posting is rejected and a planned occurrence appears in calendar only',
    () async {
      final future = now.add(const Duration(days: 10));
      await expectLater(
        repo.saveTransaction(
          TransactionInput(
            kind: 'expense',
            title: 'Future',
            walletId: wallet,
            categoryId: food,
            amountMinor: 100,
            date: future,
          ),
        ),
        throwsArgumentError,
      );
      await repo.addRecord('recurring_rules', {
        'name': 'Future plan',
        'frequency': 'daily',
        'interval': 1,
        'start_date': isoDay(future),
        'end_date': isoDay(future),
        'data_json': jsonEncode(expense(100).toJson()),
      });
      expect(
        (await repo.calendarEvents(
          future,
          future,
        )).any((r) => r['title'] == 'Future plan'),
        true,
      );
      expect((await repo.totals(DateTime(1900), DateTime(2200)))['expense'], 0);
    },
  );
  test('subscription month-end anchor survives February', () async {
    final id = await repo.addRecord('subscriptions', {
      'name': 'Monthly',
      'amount_minor': 100,
      'wallet_id': wallet,
      'category_id': food,
      'frequency': 'monthly',
      'next_date': '2026-01-31',
      'anchor_day': 31,
    });
    await repo.paySubscription(
      (await repo.records('subscriptions')).singleWhere((r) => r['id'] == id),
    );
    expect(
      (await repo.records('subscriptions')).single['next_date'],
      '2026-02-28',
    );
    await repo.paySubscription((await repo.records('subscriptions')).single);
    expect(
      (await repo.records('subscriptions')).single['next_date'],
      '2026-03-31',
    );
  });
}
