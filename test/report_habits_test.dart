import 'dart:typed_data';
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizon/core/database/repository.dart';
import 'package:mizon/core/services/file_service.dart';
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
  test(
    'wallet report preserves native USD and a historical ending balance',
    () async {
      await repo.addRate(
        'USD',
        'UZS',
        '12800',
        now.subtract(const Duration(days: 1)),
      );
      final usd = await repo.createWallet(
        name: 'Dollar cash',
        code: 'USD',
        type: 'cash',
        openingMinor: 10000,
      );
      final data = await LocalFileService(
        repo,
      ).reportData(DateTime(1900), DateTime(2200), type: 'wallets');
      final rows = (data['rows'] as List).cast<List<String>>();
      expect(rows.singleWhere((r) => r[0] == 'Dollar cash'), [
        'Dollar cash',
        '100.00',
        'USD',
      ]);
      await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Today dollars',
          walletId: usd,
          categoryId: food,
          amountMinor: 100,
          date: now,
        ),
      );
      final before = await LocalFileService(repo).reportData(
        DateTime(1900),
        now.subtract(const Duration(days: 1)),
        type: 'wallets',
      );
      expect(
        (before['rows'] as List).cast<List<String>>().singleWhere(
          (r) => r[0] == 'Dollar cash',
        )[1],
        '0.00',
      );
    },
  );
  test(
    'net worth report accounts for borrowed principal as a liability',
    () async {
      await repo.createDebt(
        name: 'Borrow',
        person: 'Friend',
        direction: 'borrow',
        walletId: wallet,
        principal: 20000,
        start: now,
        due: now.add(const Duration(days: 30)),
      );
      final data = await LocalFileService(
        repo,
      ).reportData(now, now, type: 'netWorth');
      expect(data['netWorth'], 100000000);
      final debt = await LocalFileService(
        repo,
      ).reportData(now, now, type: 'debts');
      expect((debt['rows'] as List).length, 1);
      expect(
        (debt['rows'] as List).first[2],
        Money(20000, Currency.uzs).format(),
      );
    },
  );
  test(
    'report workbook includes module rows and precise text amounts',
    () async {
      final service = LocalFileService(repo),
          bytes = await service.reportWorkbook(now, now, type: 'wallets');
      expect(bytes, isA<Uint8List>());
      final rows = await service.readImport('report.xlsx', bytes);
      expect(rows.any((r) => r.contains('Cash')), true);
      expect(rows.any((r) => r.contains('1000000.00')), true);
    },
  );
  test('PDF is generated entirely from local fonts and journal data', () async {
    final bytes = await LocalFileService(
      repo,
    ).report(now, now, type: 'wallets');
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
  });
  test('exact money guard rejects a REAL even through direct SQL', () async {
    final before = (await repo.transactions()).length;
    await expectLater(
      repo.db.run(
        "INSERT INTO budgets(id,profile_id,name,limit_minor,start_date,end_date,period) VALUES(?,?,'Bad precision',1.25,?,?,'daily')",
        [newId(), repo.scope, isoDay(now), isoDay(now)],
      ),
      throwsA(anything),
    );
    expect((await repo.transactions()).length, before);
    await repo.db.integrity();
  });
  test('malformed transaction metadata is rejected by the database', () async {
    await expectLater(
      repo.db.run(
        "INSERT INTO transactions(id,profile_id,kind,title,happened_at,local_date,created_at,metadata_json) VALUES(?,?,'expense','Bad JSON',0,?,0,'not JSON')",
        [newId(), repo.scope, isoDay(now)],
      ),
      throwsA(anything),
    );
  });
  test(
    'category hierarchy rejects cycles and parent filter includes children',
    () async {
      final child = await repo.addRecord('categories', {
        'name': 'Coffee',
        'type': 'expense',
        'parent_id': food,
        'icon': 'food',
        'color': 0xff315cf5,
      });
      await expectLater(
        repo.updateRecord('categories', food, {'parent_id': child}),
        throwsArgumentError,
      );
      await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Coffee',
          walletId: wallet,
          categoryId: child,
          amountMinor: 100,
          date: now,
        ),
      );
      expect((await repo.transactions(categoryId: food)).length, 1);
    },
  );
  test(
    'approved corrections have deterministic priority below a personal rule',
    () async {
      await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Coffee shop',
          walletId: wallet,
          categoryId: food,
          amountMinor: 100,
          date: now,
        ),
        rememberCategory: true,
      );
      final engine = await repo.categoryEngine();
      expect(engine.classify('Coffee shop').categoryId, food);
      final other = await repo.categoryId('other');
      await repo.addRecord('category_rules', {
        'keyword': 'coffee shop',
        'category_id': other,
        'priority': 0,
      });
      expect(
        (await repo.categoryEngine()).classify('Coffee shop').categoryId,
        other,
      );
    },
  );
  test(
    'savings challenge is based on actual net contributions and reverses on withdrawal',
    () async {
      final goalId = await repo.createGoal(
            'Savings',
            1000,
            now.add(const Duration(days: 30)),
          ),
          goal = (await repo.records(
            'savings_goals',
          )).singleWhere((r) => r['id'] == goalId);
      final id = await repo.addRecord('challenges', {
        'name': 'Seven days',
        'start_date': isoDay(now),
        'end_date': isoDay(now.add(const Duration(days: 6))),
        'goal_minor': 500,
      });
      final row = (await repo.records(
        'challenges',
      )).singleWhere((r) => r['id'] == id);
      expect((await repo.challengeStatus(row)).percentage, 0);
      await repo.contribute(goal, wallet, 600);
      expect((await repo.challengeStatus(row)).completed, true);
      await repo.refreshAchievements();
      expect(
        (await repo.records(
          'achievements',
        )).any((r) => r['achievement_key'] == 'challenge_7'),
        true,
      );
      await repo.contribute(goal, wallet, 200, withdraw: true);
      expect((await repo.challengeStatus(row)).percentage, 80);
      expect((await repo.challengeStatus(row)).completed, false);
    },
  );
  test('disabled gamification does not create new awards', () async {
    await repo.setSetting('gamification', 'false');
    await repo.saveTransaction(
      TransactionInput(
        kind: 'expense',
        title: 'No awards',
        walletId: wallet,
        categoryId: food,
        amountMinor: 100,
        date: now,
      ),
    );
    await repo.refreshAchievements();
    expect(await repo.records('achievements'), isEmpty);
  });
  test('habit boundaries, dates and levels remain deterministic', () {
    const engine = HabitEngine();
    expect(engine.level(0), 1);
    expect(engine.level(25), 2);
    expect(() => engine.level(-1), throwsArgumentError);
    expect(
      engine
          .challenge(
            netSaved: 0,
            target: 100,
            start: now,
            end: now,
            today: now.add(const Duration(days: 1)),
          )
          .expired,
      true,
    );
    expect(
      () => engine.challenge(
        netSaved: 1,
        target: 0,
        start: now,
        end: now,
        today: now,
      ),
      throwsArgumentError,
    );
  });
}
