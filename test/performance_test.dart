import 'dart:convert';
import 'dart:io';
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizon/core/database/repository.dart';
import 'test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    '100001 transactions: real repository save, search, summary and cursor',
    () async {
      final repo = await testRepository(opening: 100000000000);
      try {
        final wallet = (await repo.wallets()).single;
        final food = await repo.categoryId('food');
        final expense = await repo.systemAccount(
          'category:$food',
          AccountKind.expense,
          'UZS',
        );
        final now = DateTime.now();
        final seed = Stopwatch()..start();
        await repo.db.transaction(() async {
          await repo.db.run(
            """WITH RECURSIVE seq(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM seq WHERE n<100001)
          INSERT INTO transactions(id,profile_id,kind,title,happened_at,local_date,created_at)
          SELECT 'bulk-'||n,?,'expense','Item '||n,?-(n%365)*86400000-n,date(?,'-'||(n%365)||' days'),? FROM seq""",
            [
              repo.scope,
              now.millisecondsSinceEpoch,
              isoDay(now),
              now.millisecondsSinceEpoch,
            ],
          );
          await repo.db.run(
            """INSERT INTO ledger_entries(id,profile_id,transaction_id,account_id,currency_code,minor,book_minor,rate_snapshot)
          SELECT id||'-cash',profile_id,id,?,'UZS',-100,-100,'1/1' FROM transactions WHERE profile_id=? AND id LIKE 'bulk-%'""",
            [wallet['account_id'], repo.scope],
          );
          await repo.db.run(
            """INSERT INTO ledger_entries(id,profile_id,transaction_id,account_id,currency_code,minor,book_minor,rate_snapshot,category_id)
          SELECT id||'-expense',profile_id,id,?,'UZS',100,100,'1/1',? FROM transactions WHERE profile_id=? AND id LIKE 'bulk-%'""",
            [expense.id, food, repo.scope],
          );
          await repo.db.run(
            "UPDATE transactions SET status='posted' WHERE profile_id=? AND id LIKE 'bulk-%'",
            [repo.scope],
          );
        });
        await repo.rebuildSummaries();
        seed.stop();
        expect(
          (await repo.db.rows(
            "SELECT count(*) n FROM transactions WHERE id LIKE 'bulk-%'",
          )).single['n'],
          100001,
        );
        expect(
          (await repo.wallets()).single['balance'],
          100000000000 - 10000100,
        );
        Future<Map<String, Object>> measure(
          Future<void> Function() callback,
        ) async {
          final samples = <int>[];
          for (var i = 0; i < 15; i++) {
            final watch = Stopwatch()..start();
            await callback();
            watch.stop();
            samples.add(watch.elapsedMicroseconds);
          }
          samples.sort();
          return {
            'median_ms': samples[7] / 1000,
            'p95_ms': samples[13] / 1000,
            'samples': samples.length,
          };
        }

        var index = 0;
        final saves = await measure(() async {
          await repo.saveTransaction(
            TransactionInput(
              kind: 'expense',
              title: 'Timing ${index++}',
              walletId: wallet['id'] as String,
              categoryId: food,
              amountMinor: 100,
              date: now,
            ),
          );
        });
        final searches = await measure(() async {
          await repo.transactions(query: 'Item 999', limit: 60);
        });
        final report = await measure(() async {
          await repo.totals(DateTime(now.year, now.month), now);
        });
        final page = await measure(() async {
          await repo.transactions(limit: 60);
        });
        await repo.db.integrity();
        final results = {
          'environment': 'Flutter test / Linux x86_64 host; not a phone',
          'transactions': 100017,
          'sqlcipher': (await repo.db.rows(
            'PRAGMA cipher_version',
          )).single.values.first,
          'seed_seconds': seed.elapsedMilliseconds / 1000,
          'repository_save': saves,
          'repository_search': searches,
          'monthly_totals': report,
          'cursor_page': page,
          'includes':
              'Drift repository, encrypted SQLite, balanced ledger, cache updates, daily/monthly aggregation, category/tag validation and audit log',
          'device_verification': 'NOT RUN',
        };
        await Directory('evidence').create(recursive: true);
        await File(
          'evidence/flutter-host-performance.json',
        ).writeAsString(const JsonEncoder.withIndent('  ').convert(results));
      } finally {
        await cleanRepository(repo);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
