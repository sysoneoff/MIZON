part of 'repository.dart';

extension PlanningRepository on MizonRepository {
  Future<String> createDebt({
    required String name,
    required String person,
    required String direction,
    required String walletId,
    required int principal,
    required DateTime start,
    required DateTime due,
    String contact = '',
    String annualRate = '0',
  }) async {
    if (principal <= 0 || due.isBefore(civil(start))) {
      throw ArgumentError('Invalid debt terms');
    }
    final rate = DecimalRatio.parse(annualRate);
    if (rate.numerator < BigInt.zero) throw ArgumentError('Negative interest');
    final id = newId();
    await db.transaction(() async {
      final wallet = (await db.rows(
        'SELECT * FROM wallets WHERE id=? AND profile_id=? AND archived=0',
        [walletId, scope],
      )).single;
      final asset = await account(wallet['account_id'] as String);
      final borrowed = direction == 'borrow';
      if (!borrowed && direction != 'lend') {
        throw ArgumentError('Invalid debt direction');
      }
      final debtAccount = await systemAccount(
        'debt:$id',
        borrowed ? AccountKind.liability : AccountKind.asset,
        asset.currency.code,
      );
      final fx = await exchange(
        asset.currency.code,
        (await baseCurrency()).code,
        start,
      );
      final book = Money(
        principal,
        asset.currency,
      ).convert(await baseCurrency(), fx).minor;
      final tx = await _post(
        ledger.pair(
          borrowed ? OperationKind.borrow : OperationKind.lend,
          borrowed ? asset : debtAccount,
          borrowed ? debtAccount : asset,
          principal,
          book,
          rate: fx.storage,
        ),
        title: name,
        date: start,
        metadata: {
          'walletId': walletId,
          'amountMinor': principal,
          'debtId': id,
        },
      );
      await db.insert('debts', {
        'id': id,
        'profile_id': scope,
        'name': name,
        'person': person,
        'contact': contact,
        'direction': direction,
        'principal_minor': principal,
        'currency_code': asset.currency.code,
        'account_id': debtAccount.id,
        'wallet_id': walletId,
        'start_date': isoDay(start),
        'due_date': isoDay(due),
        'annual_rate': rate.storage,
        'transaction_id': tx,
      });
    });
    changed();
    return id;
  }

  Future<int> debtRemaining(DbRow debt) async {
    final row = (await db.rows(
      "SELECT minor amount FROM account_balances WHERE account_id=? AND profile_id=?",
      [debt['account_id'], scope],
    )).single;
    return debt['direction'] == 'borrow'
        ? -number(row, 'amount')
        : number(row, 'amount');
  }

  Future<void> payDebt(
    DbRow debt,
    int principal,
    int interest,
    DateTime date,
  ) async {
    await db.transaction(() async {
      final outstanding = await debtRemaining(debt),
          borrowed = debt['direction'] == 'borrow';
      final wallet = (await db.rows(
        'SELECT * FROM wallets WHERE id=? AND profile_id=?',
        [debt['wallet_id'], scope],
      )).single;
      final asset = await account(wallet['account_id'] as String),
          base = await baseCurrency();
      final fx = await exchange(asset.currency.code, base.code, date);
      final journal = ledger.repayment(
        wallet: asset,
        debt: await account(debt['account_id'] as String),
        interestExpense: await systemAccount(
          'interest',
          borrowed ? AccountKind.expense : AccountKind.income,
          asset.currency.code,
        ),
        principalMinor: principal,
        interestMinor: interest,
        rate: fx,
        base: base,
        borrowed: borrowed,
        outstandingMinor: outstanding,
      );
      final tx = await _post(
        journal,
        title: debt['name'] as String,
        date: date,
        metadata: {
          'walletId': debt['wallet_id'],
          'amountMinor': bounded(principal + interest),
          'debtId': debt['id'],
          'principalMinor': principal,
          'interestMinor': interest,
        },
      );
      await db.insert('debt_payments', {
        'id': newId(),
        'profile_id': scope,
        'debt_id': debt['id'],
        'transaction_id': tx,
        'principal_minor': principal,
        'interest_minor': interest,
        'paid_date': isoDay(date),
      });
    });
    changed();
  }

  Future<String> createLoan({
    required String name,
    required String walletId,
    required int principal,
    required String annualRate,
    required int months,
    required DateTime firstDue,
    LoanMethod method = LoanMethod.annuity,
    int monthlyFee = 0,
    int downPayment = 0,
    bool installment = false,
  }) async {
    if (downPayment < 0 ||
        downPayment >= principal ||
        (!installment && downPayment != 0)) {
      throw ArgumentError('Invalid down payment');
    }
    final financed = bounded(principal - downPayment);
    final rate = DecimalRatio.parse(annualRate), id = newId();
    final schedule = const CreditEngine().schedule(
      principal: principal,
      months: months,
      annualPercent: rate,
      firstDue: firstDue,
      method: method,
      monthlyFee: monthlyFee,
      downPayment: downPayment,
    );
    await db.transaction(() async {
      final wallet = (await db.rows(
        'SELECT * FROM wallets WHERE id=? AND profile_id=? AND archived=0',
        [walletId, scope],
      )).single;
      final asset = await account(wallet['account_id'] as String),
          base = await baseCurrency();
      final liability = await systemAccount(
        'loan:$id',
        AccountKind.liability,
        asset.currency.code,
      );
      final fx = await exchange(asset.currency.code, base.code, DateTime.now());
      String? assetWallet;
      Journal journal;
      if (installment) {
        assetWallet = await createWallet(
          name: 'Asset · $name',
          code: asset.currency.code,
          type: 'virtual',
          included: false,
        );
        final assetRow = (await db.rows(
          'SELECT account_id FROM wallets WHERE id=? AND profile_id=?',
          [assetWallet, scope],
        )).single;
        final purchased = await account(assetRow['account_id'] as String);
        final totalBook = Money(
          principal,
          asset.currency,
        ).convert(base, fx).minor;
        final financedBook = Money(
          financed,
          asset.currency,
        ).convert(base, fx).minor;
        journal = Journal(scope, OperationKind.borrow, [
          Posting(purchased, principal, totalBook, rateSnapshot: fx.storage),
          Posting(
            liability,
            -financed,
            -financedBook,
            rateSnapshot: fx.storage,
          ),
          if (downPayment > 0)
            Posting(
              asset,
              -downPayment,
              -(totalBook - financedBook),
              rateSnapshot: fx.storage,
            ),
        ]);
      } else {
        journal = ledger.pair(
          OperationKind.borrow,
          asset,
          liability,
          financed,
          Money(financed, asset.currency).convert(base, fx).minor,
          rate: fx.storage,
        );
      }
      final tx = await _post(
        journal,
        title: name,
        date: DateTime.now(),
        metadata: {
          'amountMinor': financed,
          'walletId': walletId,
          'origination': installment ? 'installment' : 'cash',
          'purchaseMinor': principal,
          'downPaymentMinor': downPayment,
        },
      );
      await db.insert('loans', {
        'id': id,
        'profile_id': scope,
        'name': name,
        'wallet_id': walletId,
        'account_id': liability.id,
        'principal_minor': financed,
        'purchase_minor': principal,
        'down_payment_minor': downPayment,
        'origination': installment ? 'installment' : 'cash',
        'asset_wallet_id': assetWallet,
        'annual_rate': rate.storage,
        'months': months,
        'method': method.name,
        'first_due': isoDay(firstDue),
        'monthly_fee': monthlyFee,
        'transaction_id': tx,
      });
      for (final installment in schedule) {
        await _insertInstallment(id, installment);
      }
    });
    changed();
    return id;
  }

  Future<void> _insertInstallment(String id, LoanInstallment part) =>
      db.insert('loan_schedules', {
        'id': newId(),
        'profile_id': scope,
        'loan_id': id,
        'number': part.number,
        'due_date': isoDay(part.due),
        'principal_minor': part.principal,
        'interest_minor': part.interest,
        'fee_minor': part.fee,
      });
  Future<List<DbRow>> loanSchedule(String id) => db.rows(
    '''SELECT s.*,t.status transaction_status FROM loan_schedules s LEFT JOIN transactions t ON t.id=s.transaction_id
      WHERE s.loan_id=? AND s.profile_id=? ORDER BY number''',
    [id, scope],
  );
  Future<int> loanRemaining(DbRow loan) async {
    final r = (await db.rows(
      "SELECT -minor amount FROM account_balances WHERE account_id=? AND profile_id=?",
      [loan['account_id'], scope],
    )).single;
    return number(r, 'amount');
  }

  Future<void> payInstallment(DbRow loan, DbRow installment) async {
    await db.transaction(() async {
      final fresh = (await db.rows(
        'SELECT s.*,t.status transaction_status FROM loan_schedules s LEFT JOIN transactions t ON t.id=s.transaction_id WHERE s.id=? AND s.profile_id=?',
        [installment['id'], scope],
      )).single;
      if (fresh['transaction_status'] == 'posted') {
        throw StateError('Already paid');
      }
      final tx = await _loanPayment(
        loan,
        number(fresh, 'principal_minor'),
        number(fresh, 'interest_minor'),
        DateTime.now(),
        fee: number(fresh, 'fee_minor'),
      );
      await db.updateRow('loan_schedules', fresh['id'] as String, scope, {
        'transaction_id': tx,
      });
    });
    changed();
  }

  Future<String> _loanPayment(
    DbRow loan,
    int principal,
    int interest,
    DateTime date, {
    int fee = 0,
  }) async {
    if (fee < 0) throw ArgumentError('Invalid payment fee');
    final outstanding = await loanRemaining(loan);
    final w = (await db.rows(
      'SELECT * FROM wallets WHERE id=? AND profile_id=?',
      [loan['wallet_id'], scope],
    )).single;
    final wallet = await account(w['account_id'] as String),
        base = await baseCurrency();
    final fx = await exchange(wallet.currency.code, base.code, date);
    final journal = principal + interest > 0
        ? ledger.repayment(
            wallet: wallet,
            debt: await account(loan['account_id'] as String),
            interestExpense: await systemAccount(
              'loan_interest',
              AccountKind.expense,
              wallet.currency.code,
            ),
            principalMinor: principal,
            interestMinor: interest,
            rate: fx,
            base: base,
            borrowed: true,
            outstandingMinor: outstanding,
          )
        : null;
    final entries = <Posting>[if (journal != null) ...journal.entries];
    if (fee > 0) {
      final feeBook = Money(fee, wallet.currency).convert(base, fx).minor;
      entries.addAll([
        Posting(
          await systemAccount(
            'loan_fee',
            AccountKind.expense,
            wallet.currency.code,
          ),
          fee,
          feeBook,
          rateSnapshot: fx.storage,
        ),
        Posting(wallet, -fee, -feeBook, rateSnapshot: fx.storage),
      ]);
    }
    return _post(
      Journal(scope, OperationKind.loanPayment, entries),
      title: loan['name'] as String,
      date: date,
      metadata: {
        'loanId': loan['id'],
        'walletId': loan['wallet_id'],
        'amountMinor': bounded(principal + interest + fee),
        'principalMinor': principal,
        'interestMinor': interest,
        'feeMinor': fee,
      },
    );
  }

  Future<void> prepayLoan(DbRow loan, int amount) async {
    await db.transaction(() async {
      final outstanding = await loanRemaining(loan);
      if (amount <= 0 || amount > outstanding) {
        throw ArgumentError('Invalid principal prepayment');
      }
      final schedule = await loanSchedule(loan['id'] as String);
      final unpaid = schedule
          .where((s) => s['transaction_status'] != 'posted')
          .toList();
      final tx = await _loanPayment(loan, amount, 0, DateTime.now());
      // Preserve paid installments; pending schedules are estimates and can be replaced.
      await db.run(
        'DELETE FROM loan_schedules WHERE loan_id=? AND profile_id=? AND (transaction_id IS NULL OR transaction_id IN (SELECT id FROM transactions WHERE status<>\'posted\'))',
        [loan['id'], scope],
      );
      final paidCount = schedule
          .where((s) => s['transaction_status'] == 'posted')
          .fold(0, (n, s) => number(s, 'number') > n ? number(s, 'number') : n);
      await db.insert('loan_schedules', {
        'id': newId(),
        'profile_id': scope,
        'loan_id': loan['id'],
        'number': paidCount + 1,
        'due_date': isoDay(DateTime.now()),
        'principal_minor': amount,
        'interest_minor': 0,
        'fee_minor': 0,
        'transaction_id': tx,
      });
      if (amount < outstanding) {
        final fresh = const CreditEngine().rescheduleAfterPrepayment(
          outstanding: outstanding,
          prepayment: amount,
          remainingMonths: unpaid.isEmpty ? 1 : unpaid.length,
          annualPercent: DecimalRatio.fromStorage(
            loan['annual_rate'] as String,
          ),
          nextDue: unpaid.isEmpty
              ? addMonths(civil(DateTime.now()), 1)
              : DateTime.parse(unpaid.first['due_date'] as String),
          method: LoanMethod.values.byName(loan['method'] as String),
        );
        for (final part in fresh) {
          await _insertInstallment(
            loan['id'] as String,
            LoanInstallment(
              paidCount + 1 + part.number,
              part.due,
              part.principal,
              part.interest,
              fee: number(loan, 'monthly_fee'),
            ),
          );
        }
      }
      await audit('loan', loan['id'] as String, 'prepayment');
    });
    changed();
  }

  Future<String> createGoal(
    String name,
    int target,
    DateTime due, {
    bool emergency = false,
    int openingMinor = 0,
  }) async {
    if (openingMinor < 0) {
      throw ArgumentError('Initial savings cannot be negative');
    }
    final id = newId(), base = await baseCurrency();
    await db.transaction(() async {
      final wallet = await createWallet(
        name: name,
        code: base.code,
        type: 'savings',
        openingMinor: openingMinor,
      );
      await db.insert('savings_goals', {
        'id': id,
        'profile_id': scope,
        'name': name,
        'target_minor': target,
        'wallet_id': wallet,
        'due_date': isoDay(due),
        'color': 0xff315cf5,
        'emergency': emergency ? 1 : 0,
      });
    });
    changed();
    return id;
  }

  Future<int> goalBalance(DbRow goal) async {
    final wallets = await this.wallets(archived: true);
    return number(
      wallets.singleWhere((w) => w['id'] == goal['wallet_id']),
      'balance',
    );
  }

  Future<void> contribute(
    DbRow goal,
    String sourceWallet,
    int amount, {
    bool withdraw = false,
  }) async {
    await db.transaction(() async {
      if (withdraw && amount > await goalBalance(goal)) {
        throw ArgumentError('Insufficient savings');
      }
      final tx = await saveTransaction(
        TransactionInput(
          kind: 'saving',
          title: goal['name'] as String,
          walletId: withdraw ? goal['wallet_id'] as String : sourceWallet,
          targetWalletId: withdraw ? sourceWallet : goal['wallet_id'] as String,
          amountMinor: amount,
          date: DateTime.now(),
        ),
        allowDuplicate: true,
      );
      await db.insert('savings_contributions', {
        'id': newId(),
        'profile_id': scope,
        'goal_id': goal['id'],
        'transaction_id': tx,
        'minor': withdraw ? -amount : amount,
      });
    });
    changed();
  }

  Future<BudgetResult> budgetStatus(DbRow budget, {DateTime? today}) async {
    final start = DateTime.parse(budget['start_date'] as String),
        end = DateTime.parse(budget['end_date'] as String);
    final where = <String>[
      "t.profile_id=?",
      "t.status='posted'",
      "a.kind='expense'",
      't.local_date BETWEEN ? AND ?',
    ];
    final args = <Object?>[scope, isoDay(start), isoDay(end)];
    if (budget['category_id'] != null) {
      final family = await categoryFamily(budget['category_id'] as String);
      where.add(
        "coalesce((SELECT value FROM settings WHERE scope=t.profile_id AND key='category_merge.'||e.category_id),e.category_id) IN (${List.filled(family.length, '?').join(',')})",
      );
      args.addAll(family);
    }
    if (budget['wallet_id'] != null) {
      where.add(
        'EXISTS(SELECT 1 FROM ledger_entries ew JOIN wallets w ON w.account_id=ew.account_id WHERE ew.transaction_id=t.id AND w.id=?)',
      );
      args.add(budget['wallet_id']);
    }
    if (budget['member_id'] != null) {
      where.add(
        '(t.member_id=? OR EXISTS(SELECT 1 FROM transaction_participants p WHERE p.transaction_id=t.id AND p.member_id=?))',
      );
      args.addAll([budget['member_id'], budget['member_id']]);
    }
    var spent = number(
      (await db.rows(
        'SELECT coalesce(sum(e.book_minor),0) amount FROM ledger_entries e JOIN accounts a ON a.id=e.account_id JOIN transactions t ON t.id=e.transaction_id WHERE ${where.join(' AND ')}',
        args,
      )).single,
      'amount',
    );
    if (budget['member_id'] != null) {
      final portions = await db.rows(
        "SELECT t.id,t.member_id parent_member,sum(e.book_minor) eligible,(SELECT coalesce(sum(ee.book_minor),0) FROM ledger_entries ee JOIN accounts aa ON aa.id=ee.account_id WHERE ee.transaction_id=t.id AND aa.kind='expense') total_expense,(SELECT p.book_minor FROM transaction_participants p WHERE p.transaction_id=t.id AND p.member_id=?) share,(SELECT count(*) FROM transaction_participants p WHERE p.transaction_id=t.id) participants FROM ledger_entries e JOIN accounts a ON a.id=e.account_id JOIN transactions t ON t.id=e.transaction_id WHERE ${where.join(' AND ')} GROUP BY t.id",
        [budget['member_id'], ...args],
      );
      spent = 0;
      for (final portion in portions) {
        final total = number(portion, 'total_expense');
        if (total == 0) continue;
        final share =
            portion['share'] as int? ??
            (number(portion, 'participants') == 0 &&
                    portion['parent_member'] == budget['member_id']
                ? total
                : 0);
        spent = bounded(
          spent +
              roundRatio(
                BigInt.from(number(portion, 'eligible')) *
                    BigInt.from(share) *
                    BigInt.from(total.sign),
                BigInt.from(total.abs()),
              ),
        );
      }
    }
    final periods = await db.rows(
      'SELECT carry_minor FROM budget_periods WHERE budget_id=? AND start_date=?',
      [budget['id'], isoDay(start)],
    );
    return const BudgetEngine().evaluate(
      limit: number(budget, 'limit_minor'),
      eligibleExpenses: spent,
      endInclusive: end,
      today: today ?? DateTime.now(),
      carry: periods.isEmpty ? 0 : number(periods.single, 'carry_minor'),
      thresholds: (budget['thresholds'] as String)
          .split(',')
          .map(int.parse)
          .toList(),
    );
  }

  Future<void> catchUp() async {
    if (profileId == null) return;
    await atomic(() async {
      final rules = await records('recurring_rules');
      for (final row in rules) {
        final done = await db.rows(
          'SELECT id FROM recurring_occurrences WHERE rule_id=? AND profile_id=?',
          [row['id'], scope],
        );
        final rule = RecurringRule(
          id: row['id'] as String,
          start: DateTime.parse(row['start_date'] as String),
          end: row['end_date'] == null
              ? null
              : DateTime.parse(row['end_date'] as String),
          frequency: Frequency.values.byName(row['frequency'] as String),
          interval: number(row, 'interval'),
          autoPost: row['auto_post'] == 1,
          paused: row['paused'] == 1,
        );
        for (final occurrence in const RecurringEngine().due(
          rule,
          DateTime.now(),
          existing: done.map((r) => r['id'] as String).toSet(),
        )) {
          await db.insert('recurring_occurrences', {
            'id': occurrence.id,
            'profile_id': scope,
            'rule_id': rule.id,
            'due_date': isoDay(occurrence.date),
            'status': 'pending',
          }, ignore: true);
        }
        if (rule.autoPost && !rule.paused) {
          final pending = await db.rows(
            "SELECT id FROM recurring_occurrences WHERE rule_id=? AND profile_id=? AND status IN ('pending','failed') ORDER BY due_date",
            [rule.id, scope],
          );
          for (final occurrence in pending) {
            try {
              await postOccurrence(occurrence['id'] as String, automatic: true);
            } catch (_) {
              await db.run(
                "UPDATE recurring_occurrences SET status='failed' WHERE id=? AND profile_id=?",
                [occurrence['id'], scope],
              );
            }
          }
        }
      }
      await _rollBudgets();
      await refreshAchievements();
    });
    changed();
  }

  Future<void> postOccurrence(String id, {bool automatic = false}) async {
    await db.transaction(() async {
      final rows = await db.rows(
        'SELECT o.*,r.data_json FROM recurring_occurrences o JOIN recurring_rules r ON r.id=o.rule_id WHERE o.id=? AND o.profile_id=?',
        [id, scope],
      );
      if (rows.isEmpty ||
          !['pending', 'failed'].contains(rows.single['status'])) {
        return;
      }
      final row = rows.single;
      final data = jsonDecode(row['data_json'] as String) as DbRow;
      final original = TransactionInput.fromJson(data).date,
          day = DateTime.parse(row['due_date'] as String);
      final planned = DateTime(
        day.year,
        day.month,
        day.day,
        original.hour,
        original.minute,
        original.second,
      );
      if (automatic && planned.isAfter(DateTime.now())) return;
      final actual = planned.isAfter(DateTime.now()) ? DateTime.now() : planned;
      final tx = await saveTransaction(
        TransactionInput.fromJson(data, date: actual, occurrenceId: id),
        allowDuplicate: true,
      );
      await db.run(
        "UPDATE recurring_occurrences SET status='posted',transaction_id=? WHERE id=? AND profile_id=?",
        [tx, id, scope],
      );
    });
    changed();
  }

  Future<void> _rollBudgets() async {
    final today = isoDay(DateTime.now());
    final budgets = await db.rows(
      'SELECT * FROM budgets WHERE profile_id=? AND repeating=1 AND archived=0 AND end_date<?',
      [scope, today],
    );
    for (var budget in budgets) {
      var iterations = 0;
      while ((budget['end_date'] as String).compareTo(today) < 0) {
        if (++iterations > 4000) throw StateError('Budget catch-up limit');
        final status = await budgetStatus(budget);
        final start = DateTime.parse(budget['start_date'] as String),
            end = DateTime.parse(budget['end_date'] as String);
        final nextStart = end.add(const Duration(days: 1));
        final nextEnd = switch (budget['period']) {
          'monthly' => DateTime.utc(nextStart.year, nextStart.month + 1, 0),
          'yearly' => DateTime.utc(
            nextStart.year + 1,
            nextStart.month,
            nextStart.day,
          ).subtract(const Duration(days: 1)),
          _ => nextStart.add(Duration(days: end.difference(start).inDays)),
        };
        await db.run(
          'UPDATE budget_periods SET limit_minor=?,spent_minor=? WHERE budget_id=? AND profile_id=? AND start_date=?',
          [
            status.limit,
            status.spent,
            budget['id'],
            scope,
            budget['start_date'],
          ],
        );
        await db.insert('budget_periods', {
          'id': newId(),
          'profile_id': scope,
          'budget_id': budget['id'],
          'start_date': budget['start_date'],
          'end_date': budget['end_date'],
          'carry_minor': 0,
          'limit_minor': status.limit,
          'spent_minor': status.spent,
        }, ignore: true);
        await db.insert('budget_periods', {
          'id': newId(),
          'profile_id': scope,
          'budget_id': budget['id'],
          'start_date': isoDay(nextStart),
          'end_date': isoDay(nextEnd),
          'carry_minor': budget['rollover'] == 1
              ? status.remaining.clamp(0, maxMinor)
              : 0,
        }, ignore: true);
        await db.updateRow('budgets', budget['id'] as String, scope, {
          'start_date': isoDay(nextStart),
          'end_date': isoDay(nextEnd),
        });
        budget = {
          ...budget,
          'start_date': isoDay(nextStart),
          'end_date': isoDay(nextEnd),
        };
      }
    }
  }

  Future<List<DbRow>> calendarEvents(DateTime start, DateTime end) async {
    final events = <DbRow>[];
    for (final tx in await transactions(from: start, to: end, limit: 100000)) {
      events.add({...tx, 'date': tx['local_date'], 'event_type': tx['kind']});
    }
    for (final spec in [
      ('debts', 'due_date', 'debt'),
      ('savings_goals', 'due_date', 'saving'),
      ('subscriptions', 'next_date', 'subscription'),
      ('loan_schedules', 'due_date', 'loan'),
      ('recurring_occurrences', 'due_date', 'recurring'),
    ]) {
      final rows = await db.rows(
        'SELECT * FROM ${spec.$1} WHERE profile_id=? AND ${spec.$2} BETWEEN ? AND ?',
        [scope, isoDay(start), isoDay(end)],
      );
      for (final row in rows) {
        if (spec.$1 == 'debts' && await debtRemaining(row) == 0) continue;
        if (spec.$1 == 'subscriptions' && row['active'] != 1) continue;
        if (spec.$1 == 'savings_goals' &&
            (row['archived'] == 1 ||
                await goalBalance(row) >= number(row, 'target_minor'))) {
          continue;
        }
        if (spec.$1 == 'recurring_occurrences' &&
            !['pending', 'failed'].contains(row['status'])) {
          continue;
        }
        if (spec.$1 == 'loan_schedules' && row['transaction_id'] != null) {
          final tx = await db.rows(
            'SELECT status FROM transactions WHERE id=? AND profile_id=?',
            [row['transaction_id'], scope],
          );
          if (tx.isNotEmpty && tx.single['status'] == 'posted') continue;
        }
        String? linkedName;
        if (spec.$1 == 'loan_schedules') {
          linkedName =
              (await db.rows(
                    'SELECT name FROM loans WHERE id=? AND profile_id=?',
                    [row['loan_id'], scope],
                  )).single['name']
                  as String;
        }
        if (spec.$1 == 'recurring_occurrences') {
          linkedName =
              (await db.rows(
                    'SELECT name FROM recurring_rules WHERE id=? AND profile_id=?',
                    [row['rule_id'], scope],
                  )).single['name']
                  as String;
        }
        events.add({
          ...row,
          'date': row[spec.$2],
          'title': row['name'] ?? linkedName ?? spec.$3,
          'event_type': spec.$3,
        });
      }
    }
    for (final row in await records('recurring_rules')) {
      final existing = (await db.rows(
        'SELECT id FROM recurring_occurrences WHERE rule_id=? AND profile_id=?',
        [row['id'], scope],
      )).map((r) => r['id'] as String).toSet();
      final rule = RecurringRule(
        id: row['id'] as String,
        start: DateTime.parse(row['start_date'] as String),
        end: row['end_date'] == null
            ? null
            : DateTime.parse(row['end_date'] as String),
        frequency: Frequency.values.byName(row['frequency'] as String),
        interval: number(row, 'interval'),
        paused: row['paused'] == 1,
      );
      for (final occurrence in const RecurringEngine().due(
        rule,
        end,
        existing: existing,
      )) {
        if (occurrence.date.isBefore(civil(start))) continue;
        events.add({
          'id': occurrence.id,
          'rule_id': rule.id,
          'title': row['name'],
          'date': isoDay(occurrence.date),
          'event_type': 'recurring',
          'status': 'pending',
        });
      }
    }
    events.sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
    return events;
  }

  Future<void> paySubscription(DbRow subscription) async {
    await db.transaction(() async {
      final fresh = (await db.rows(
        'SELECT * FROM subscriptions WHERE id=? AND profile_id=? AND active=1',
        [subscription['id'], scope],
      )).single;
      if (fresh['next_date'] != subscription['next_date']) {
        throw StateError(
          'This subscription period was already recorded. Refresh its next date.',
        );
      }
      subscription = fresh;
      await saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: subscription['name'] as String,
          walletId: subscription['wallet_id'] as String,
          categoryId: subscription['category_id'] as String,
          amountMinor: number(subscription, 'amount_minor'),
          date: DateTime.now(),
        ),
        allowDuplicate: true,
      );
      final date = DateTime.parse(subscription['next_date'] as String);
      final next = switch (subscription['frequency']) {
        'weekly' => date.add(const Duration(days: 7)),
        'yearly' => addMonths(
          date,
          12,
          anchorDay: number(subscription, 'anchor_day'),
        ),
        _ => addMonths(date, 1, anchorDay: number(subscription, 'anchor_day')),
      };
      await db.updateRow('subscriptions', subscription['id'] as String, scope, {
        'next_date': isoDay(next),
      });
    });
    changed();
  }
}
