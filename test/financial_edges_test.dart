import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizon/core/database/repository.dart';
import 'test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MizonRepository repo;
  late String wallet, food;
  final now = DateTime.now();
  setUp(() async {
    repo = await testRepository();
    wallet = (await repo.wallets()).single['id'] as String;
    food = await repo.categoryId('food');
  });
  tearDown(() => cleanRepository(repo));
  Future<String> member(String name) =>
      repo.addRecord('profile_members', {'name': name});
  test(
    'member shares balance exactly and refund reverses the same shares',
    () async {
      final a = await member('A'), b = await member('B');
      await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Family',
          walletId: wallet,
          categoryId: food,
          amountMinor: 10001,
          date: now,
          participants: {a: 6000, b: 4001},
        ),
      );
      expect(await repo.memberSpent(a, now, now), 6000);
      expect(await repo.memberSpent(b, now, now), 4001);
      await repo.saveTransaction(
        TransactionInput(
          kind: 'refund',
          title: 'Returned family',
          walletId: wallet,
          categoryId: food,
          amountMinor: 10001,
          date: now,
          participants: {a: 6000, b: 4001},
        ),
      );
      expect(await repo.memberSpent(a, now, now), 0);
      expect(await repo.memberSpent(b, now, now), 0);
      await repo.db.integrity();
    },
  );
  test('invalid member share leaves no partial financial record', () async {
    final a = await member('A');
    await expectLater(
      repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Invalid shares',
          walletId: wallet,
          categoryId: food,
          amountMinor: 100,
          date: now,
          participants: {a: 99},
        ),
      ),
      throwsArgumentError,
    );
    expect(await repo.totalBalance(), 100000000);
    expect(await repo.transactions(query: 'Invalid shares'), isEmpty);
    await repo.db.integrity();
  });
  test(
    'member category and wallet budget uses proportional category shares',
    () async {
      final a = await member('A'),
          b = await member('B'),
          transport = await repo.categoryId('transport');
      await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Two categories',
          walletId: wallet,
          amountMinor: 10000,
          date: now,
          splits: {food: 6000, transport: 4000},
          participants: {a: 2500, b: 7500},
        ),
      );
      final id = await repo.addRecord('budgets', {
        'name': 'A food',
        'limit_minor': 5000,
        'start_date': isoDay(now),
        'end_date': isoDay(now),
        'period': 'daily',
        'wallet_id': wallet,
        'category_id': food,
        'member_id': a,
      });
      final budget = (await repo.records(
        'budgets',
      )).singleWhere((r) => r['id'] == id);
      expect((await repo.budgetStatus(budget)).spent, 1500);
    },
  );
  test(
    'installment finances an asset and down payment without false cash or income',
    () async {
      final id = await repo.createLoan(
        name: 'Computer',
        walletId: wallet,
        principal: 100000,
        downPayment: 20000,
        installment: true,
        annualRate: '0',
        months: 10,
        firstDue: now,
      );
      final loan = (await repo.records(
        'loans',
      )).singleWhere((r) => r['id'] == id);
      expect(await repo.loanRemaining(loan), 80000);
      expect(await repo.totalBalance(), 99980000);
      expect(await repo.netWorth(), 100000000);
      final asset = (await repo.wallets()).singleWhere(
        (w) => w['id'] == loan['asset_wallet_id'],
      );
      expect(asset['balance'], 100000);
      expect(asset['included'], 0);
      final totals = await repo.totals(now, now);
      expect(totals['income'], 0);
      expect(totals['expense'], 0);
      await repo.db.integrity();
    },
  );
  test('interest and service fee are separate expense accounts', () async {
    final id = await repo.createLoan(
      name: 'Credit fee',
      walletId: wallet,
      principal: 120000,
      annualRate: '12',
      months: 12,
      monthlyFee: 500,
      firstDue: now,
    );
    final loan = (await repo.records(
          'loans',
        )).singleWhere((r) => r['id'] == id),
        part = (await repo.loanSchedule(id)).first;
    await repo.payInstallment(loan, part);
    final rows = await repo.db.rows(
      "SELECT a.system_key,sum(e.minor) amount FROM ledger_entries e JOIN accounts a ON a.id=e.account_id JOIN transactions t ON t.id=e.transaction_id WHERE t.profile_id=? AND t.kind='loanPayment' AND a.kind='expense' GROUP BY a.system_key",
      [repo.scope],
    );
    expect(
      rows.singleWhere((r) => r['system_key'] == 'loan_interest')['amount'],
      1200,
    );
    expect(
      rows.singleWhere((r) => r['system_key'] == 'loan_fee')['amount'],
      500,
    );
    expect((await repo.totals(now, now))['expense'], 1700);
    await repo.db.integrity();
  });
  test(
    'out-of-order installment followed by prepayment has unique numbering',
    () async {
      final id = await repo.createLoan(
        name: 'Credit',
        walletId: wallet,
        principal: 120000,
        annualRate: '0',
        months: 12,
        firstDue: now,
      );
      final loan = (await repo.records(
        'loans',
      )).singleWhere((r) => r['id'] == id);
      await repo.payInstallment(loan, (await repo.loanSchedule(id))[8]);
      await repo.prepayLoan(loan, 10000);
      final schedule = await repo.loanSchedule(id);
      expect(schedule.map((s) => s['number']).toSet().length, schedule.length);
      expect(await repo.loanRemaining(loan), 100000);
      await repo.db.integrity();
    },
  );
  test('a display preference does not invalidate finance queries', () async {
    var calls = 0;
    Future<int> query() async => ++calls;
    expect(await repo.cachedQuery('test', query), 1);
    await repo.setSetting('number_format', 'space');
    expect(await repo.cachedQuery('test', query), 1);
    await repo.saveTransaction(
      TransactionInput(
        kind: 'expense',
        title: 'Invalidate',
        walletId: wallet,
        categoryId: food,
        amountMinor: 1,
        date: now,
      ),
    );
    expect(await repo.cachedQuery('test', query), 2);
  });
  test('standard deviation and hierarchy reject unsupported edge cases', () {
    const engine = FinanceEngine();
    expect(engine.standardDeviation([]), isNull);
    expect(engine.standardDeviation([1]), isNull);
    expect(engine.standardDeviation([2, 2, 2]), 0);
    expect(engine.standardDeviation([0, 1]), 0);
    expect(engine.standardDeviation([0, 3]), 2);
    expect(engine.standardDeviation([2, 4, 4, 4, 5, 5, 7, 9]), 2);
    expect(
      () => CategoryEngine.validateHierarchy({'a': null, 'b': 'a'}, 'a', 'b'),
      throwsArgumentError,
    );
    expect(
      () => CategoryEngine.validateHierarchy({'a': null, 'b': 'a'}, 'c', 'b'),
      returnsNormally,
    );
  });
}
