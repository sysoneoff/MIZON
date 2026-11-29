import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:finance_core/finance_core.dart';
import '../security/security_service.dart';
import 'database.dart';

part 'planning_repository.dart';

typedef DbRow = Map<String, dynamic>;
String newId() =>
    base64UrlEncode(SecurityService.randomBytes(18)).replaceAll('=', '');
String isoDay(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
int number(DbRow row, String key) => row[key] as int? ?? 0;

class MissingRate implements Exception {
  final String from, to, date;
  const MissingRate(this.from, this.to, this.date);
  @override
  String toString() => 'Manual exchange rate required: $from → $to ($date)';
}

class TransactionInput {
  final String kind, title, walletId;
  final int amountMinor;
  final DateTime date;
  final String? categoryId,
      targetWalletId,
      memberId,
      replacesId,
      importBatchId,
      occurrenceId;
  final String note;
  final int? receivedMinor;
  final int feeMinor;
  final List<String> tags;
  final Map<String, int> splits;
  final Map<String, int> participants;
  const TransactionInput({
    required this.kind,
    required this.title,
    required this.walletId,
    required this.amountMinor,
    required this.date,
    this.categoryId,
    this.targetWalletId,
    this.memberId,
    this.note = '',
    this.receivedMinor,
    this.feeMinor = 0,
    this.tags = const [],
    this.splits = const {},
    this.participants = const {},
    this.replacesId,
    this.importBatchId,
    this.occurrenceId,
  });
  DbRow toJson() => {
    'kind': kind,
    'title': title,
    'walletId': walletId,
    'amountMinor': amountMinor,
    'date': date.toIso8601String(),
    'categoryId': categoryId,
    'targetWalletId': targetWalletId,
    'memberId': memberId,
    'note': note,
    'receivedMinor': receivedMinor,
    'feeMinor': feeMinor,
    'tags': tags,
    'splits': splits,
    'participants': participants,
  };
  factory TransactionInput.fromJson(
    DbRow row, {
    DateTime? date,
    String? occurrenceId,
  }) => TransactionInput(
    kind: row['kind'] as String,
    title: row['title'] as String,
    walletId: row['walletId'] as String,
    amountMinor: row['amountMinor'] as int,
    date: date ?? DateTime.parse(row['date'] as String),
    categoryId: row['categoryId'] as String?,
    targetWalletId: row['targetWalletId'] as String?,
    memberId: row['memberId'] as String?,
    note: row['note'] as String? ?? '',
    receivedMinor: row['receivedMinor'] as int?,
    feeMinor: row['feeMinor'] as int? ?? 0,
    tags: (row['tags'] as List? ?? []).cast<String>(),
    splits: (row['splits'] as Map? ?? {}).map(
      (k, v) => MapEntry(k as String, v as int),
    ),
    participants: (row['participants'] as Map? ?? {}).map(
      (k, v) => MapEntry(k as String, v as int),
    ),
    occurrenceId: occurrenceId,
  );
}

class MizonRepository {
  final MizonDatabase db;
  final Directory directory;
  final SecurityService security;
  final changes = StreamController<int>.broadcast();
  String? profileId;
  int revision = 0;
  final _topicRevisions = <String, int>{};
  final _queryCache = <String, Future<dynamic>>{};
  final LedgerEngine ledger = const LedgerEngine();
  MizonRepository(this.db, this.directory, this.security);
  static final Object _batchZoneKey = Object();
  Future<T> atomic<T>(Future<T> Function() work) async {
    if (Zone.current[_batchZoneKey] != null) return db.transaction(work);
    final pending = <String>{};
    final result = await runZoned(
      () => db.transaction(work),
      zoneValues: {_batchZoneKey: pending},
    );
    for (final topic in pending) {
      changed(topic: topic);
    }
    return result;
  }

  int revisionFor(String topic) => _topicRevisions[topic] ?? 0;
  Future<T> cachedQuery<T>(String key, Future<T> Function() load) {
    final signature =
        '$profileId:${isoDay(DateTime.now())}:$key:${revisionFor('finance')}:${revisionFor('planning')}';
    final existing = _queryCache[signature];
    if (existing != null) return existing as Future<T>;
    final future = load();
    _queryCache[signature] = future;
    if (_queryCache.length > 6) _queryCache.remove(_queryCache.keys.first);
    return future;
  }

  void invalidateQueries() => _queryCache.clear();
  void changed({String topic = 'finance'}) {
    final pending = Zone.current[_batchZoneKey] as Set<String>?;
    if (pending != null) {
      pending.add(topic);
      return;
    }
    if (topic == 'finance' || topic == 'planning') invalidateQueries();
    revision++;
    _topicRevisions.update(topic, (n) => n + 1, ifAbsent: () => 1);
    if (!changes.isClosed) changes.add(revision);
  }

  String get scope => profileId ?? (throw StateError('Create a profile first'));
  Future<void> initialize() async {
    await db.transaction(() async {
      for (final currency in Currency.defaults) {
        await db.insert('currencies', {
          'code': currency.code,
          'decimals': currency.decimals,
          'name': currency.code,
        }, ignore: true);
      }
    });
    final profiles = await listProfiles();
    final selected = await setting('active_profile', scope: 'app');
    if (profiles.isNotEmpty) {
      profileId = profiles.any((p) => p['id'] == selected)
          ? selected
          : profiles.first['id'] as String;
    }
  }

  Future<String?> setting(String key, {String? scope}) async {
    final rows = await db.rows(
      'SELECT value FROM settings WHERE scope=? AND key=?',
      [scope ?? profileId ?? 'app', key],
    );
    return rows.isEmpty ? null : rows.single['value'] as String;
  }

  Future<void> setSetting(String key, String value, {String? scope}) async {
    await db.run(
      'INSERT INTO settings(scope,key,value) VALUES(?,?,?) ON CONFLICT(scope,key) DO UPDATE SET value=excluded.value',
      [scope ?? profileId ?? 'app', key, value],
    );
    changed(
      topic:
          ['active_profile', 'financial_day', 'week_start'].contains(key) ||
              key.startsWith('category_merge.')
          ? 'finance'
          : key == 'dashboard_widgets'
          ? 'planning'
          : 'settings',
    );
  }

  Future<List<DbRow>> listProfiles() =>
      db.rows('SELECT * FROM profiles WHERE archived=0 ORDER BY created_at');
  Future<DbRow> profile() async =>
      (await db.rows('SELECT * FROM profiles WHERE id=?', [scope])).single;
  Future<Currency> baseCurrency() async =>
      currency((await profile())['base_currency'] as String);
  Future<Currency> currency(String code) async {
    final row = (await db.rows('SELECT * FROM currencies WHERE code=?', [
      code,
    ])).single;
    return Currency(code, row['decimals'] as int);
  }

  Future<void> switchProfile(String id) async {
    if ((await db.rows('SELECT id FROM profiles WHERE id=? AND archived=0', [
      id,
    ])).isEmpty) {
      throw ArgumentError('Unknown profile');
    }
    profileId = id;
    await setSetting('active_profile', id, scope: 'app');
  }

  Future<String> createProfile({
    required String name,
    required String type,
    required String baseCode,
    required String walletName,
    int openingMinor = 0,
  }) async {
    final previous = profileId;
    final id = newId();
    try {
      await db.transaction(() async {
        await db.insert('profiles', {
          'id': id,
          'name': name.trim(),
          'type': type,
          'base_currency': baseCode,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        });
        profileId = id;
        var index = 0;
        for (final key in [...CategoryEngine.words.keys, 'other']) {
          final income = ['salary', 'business', 'gift'].contains(key);
          await db.insert('categories', {
            'id': newId(),
            'profile_id': id,
            'name': key,
            'type': income ? 'income' : 'expense',
            'icon': key,
            'color': [
              0xff315cf5,
              0xff16a34a,
              0xfff59e0b,
              0xff8b5cf6,
              0xffec4899,
            ][index % 5],
            'system_key': key,
            'essential': ['food', 'home', 'health', 'education'].contains(key)
                ? 1
                : 0,
            'sort_order': index++,
          });
        }
        await createWallet(
          name: walletName,
          code: baseCode,
          type: 'cash',
          openingMinor: openingMinor,
        );
        await db.insert('profile_members', {
          'id': newId(),
          'profile_id': id,
          'name': name.trim(),
          'role': 'owner',
        });
      });
      await setSetting('active_profile', id, scope: 'app');
      changed();
      return id;
    } catch (_) {
      profileId = previous;
      rethrow;
    }
  }

  Future<String> createWallet({
    required String name,
    required String code,
    required String type,
    int openingMinor = 0,
    int color = 0xff315cf5,
    bool included = true,
    String? memberId,
    String icon = 'wallet',
  }) async {
    final id = newId(), accountId = newId();
    await db.transaction(() async {
      await db.insert('accounts', {
        'id': accountId,
        'profile_id': scope,
        'name': name.trim(),
        'kind': 'asset',
        'currency_code': code,
      });
      await db.insert('wallets', {
        'id': id,
        'profile_id': scope,
        'account_id': accountId,
        'currency_code': code,
        'name': name.trim(),
        'type': type,
        'color': color,
        'included': included ? 1 : 0,
        'member_id': memberId,
        'icon': icon,
        'sort_order': DateTime.now().millisecondsSinceEpoch,
      });
      if (openingMinor != 0) {
        final asset = await account(accountId),
            equity = await systemAccount('opening', AccountKind.equity, code);
        final rate = await exchange(
          code,
          (await baseCurrency()).code,
          DateTime.now(),
        );
        final book = Money(
          openingMinor.abs(),
          asset.currency,
        ).convert(await baseCurrency(), rate).minor;
        await _post(
          ledger.pair(
            OperationKind.opening,
            openingMinor > 0 ? asset : equity,
            openingMinor > 0 ? equity : asset,
            openingMinor.abs(),
            book,
            rate: rate.storage,
          ),
          title: name,
          date: DateTime.now(),
        );
      }
    });
    changed();
    return id;
  }

  Future<List<DbRow>> wallets({bool archived = false}) => db.rows(
    '''SELECT w.*,c.decimals currency_decimals,coalesce(b.minor,0) balance FROM wallets w JOIN currencies c ON c.code=w.currency_code LEFT JOIN account_balances b ON b.account_id=w.account_id
      WHERE w.profile_id=? ${archived ? '' : 'AND w.archived=0'} ORDER BY sort_order''',
    [scope],
  );
  Future<LedgerAccount> account(String id) async {
    final rows = await db.rows(
      'SELECT * FROM accounts WHERE id=? AND profile_id=?',
      [id, scope],
    );
    if (rows.isEmpty) throw ArgumentError('Account outside active profile');
    final r = rows.single;
    return LedgerAccount(
      r['id'] as String,
      scope,
      AccountKind.values.byName(r['kind'] as String),
      await currency(r['currency_code'] as String),
    );
  }

  Future<LedgerAccount> systemAccount(
    String key,
    AccountKind kind,
    String code,
  ) async {
    var rows = await db.rows(
      'SELECT id FROM accounts WHERE profile_id=? AND system_key=? AND currency_code=?',
      [scope, key, code],
    );
    if (rows.isEmpty) {
      final id = newId();
      await db.insert('accounts', {
        'id': id,
        'profile_id': scope,
        'name': key,
        'system_key': key,
        'kind': kind.name,
        'currency_code': code,
      });
      return account(id);
    }
    return account(rows.single['id'] as String);
  }

  Future<DecimalRatio> exchange(String from, String to, DateTime at) async {
    if (from == to) return DecimalRatio.one();
    final day = isoDay(at);
    final rates = await db.rows(
      'SELECT ratio FROM exchange_rates WHERE profile_id=? AND from_code=? AND to_code=? AND rate_date<=? ORDER BY rate_date DESC LIMIT 1',
      [scope, from, to, day],
    );
    if (rates.isNotEmpty) {
      return DecimalRatio.fromStorage(rates.single['ratio'] as String);
    }
    final inverse = await db.rows(
      'SELECT ratio FROM exchange_rates WHERE profile_id=? AND from_code=? AND to_code=? AND rate_date<=? ORDER BY rate_date DESC LIMIT 1',
      [scope, to, from, day],
    );
    if (inverse.isNotEmpty) {
      return DecimalRatio.fromStorage(
        inverse.single['ratio'] as String,
      ).inverse;
    }
    throw MissingRate(from, to, day);
  }

  Future<void> addRate(
    String from,
    String to,
    String rate,
    DateTime date,
  ) async {
    final parsed = DecimalRatio.parse(rate);
    if (parsed.numerator <= BigInt.zero) {
      throw ArgumentError('A positive rate is required');
    }
    await db.run(
      '''INSERT INTO exchange_rates(id,profile_id,from_code,to_code,ratio,rate_date,created_at) VALUES(?,?,?,?,?,?,?)
      ON CONFLICT(profile_id,from_code,to_code,rate_date) DO UPDATE SET ratio=excluded.ratio,created_at=excluded.created_at''',
      [
        newId(),
        scope,
        from,
        to,
        parsed.storage,
        isoDay(date),
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
    changed();
  }

  Future<List<DbRow>> categories({
    String? type,
    bool archived = false,
  }) => db.rows(
    'SELECT * FROM categories WHERE profile_id=? ${type == null ? '' : 'AND type=?'} ${archived ? '' : 'AND archived=0'} ORDER BY sort_order,name',
    [scope, if (type != null) type],
  );
  Future<String> categoryId(String key, {String type = 'expense'}) async {
    var r = await db.rows(
      'SELECT id FROM categories WHERE profile_id=? AND system_key=? AND type=?',
      [scope, key, type],
    );
    if (r.isEmpty) r = await categories(type: type);
    final id = r.first['id'] as String;
    final merged = await setting('category_merge.$id');
    if (merged != null) return merged;
    final active = await db.rows(
      'SELECT id FROM categories WHERE id=? AND archived=0',
      [id],
    );
    if (active.isNotEmpty) return id;
    return (await categories(type: type)).first['id'] as String;
  }

  Future<CategoryEngine> categoryEngine() async {
    final rules = await db.rows(
      'SELECT * FROM category_rules WHERE profile_id=?',
      [scope],
    );
    return CategoryEngine(
      userRules: rules
          .map(
            (r) => CategoryRule(
              r['keyword'] as String,
              r['category_id'] as String,
              priority: r['priority'] as int,
            ),
          )
          .toList(),
    );
  }

  Future<List<DbRow>> memberLimitWarnings(TransactionInput input) async {
    if (input.kind != 'expense') return [];
    final wallet = (await db.rows(
      'SELECT currency_code FROM wallets WHERE id=? AND profile_id=?',
      [input.walletId, scope],
    )).single;
    final cur = await currency(wallet['currency_code'] as String),
        base = await baseCurrency(),
        fx = await exchange(
          wallet['currency_code'] as String,
          (await baseCurrency()).code,
          input.date,
        );
    final allocations = input.participants.isNotEmpty
        ? input.participants
        : {if (input.memberId != null) input.memberId!: input.amountMinor};
    final result = <DbRow>[];
    final entries = allocations.entries.toList();
    var assigned = 0;
    final book = Money(input.amountMinor, cur).convert(base, fx).minor;
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      final share = index == entries.length - 1
          ? book - assigned
          : roundRatio(
              BigInt.from(book) * BigInt.from(entry.value),
              BigInt.from(input.amountMinor),
            );
      assigned += share;
      final member = (await db.rows(
        'SELECT * FROM profile_members WHERE id=? AND profile_id=?',
        [entry.key, scope],
      )).single;
      if (member['limit_minor'] == null) continue;
      final spent = await memberSpent(
        entry.key,
        DateTime(input.date.year, input.date.month),
        DateTime(input.date.year, input.date.month + 1, 0),
        excludeTransaction: input.replacesId,
      );
      final projected = bounded(spent + share);
      if (projected > number(member, 'limit_minor')) {
        result.add({...member, 'projected': projected, 'currency': base});
      }
    }
    return result;
  }

  Future<String> saveTransaction(
    TransactionInput input, {
    bool allowDuplicate = false,
    bool rememberCategory = false,
  }) async {
    if (input.title.trim().isEmpty ||
        input.title.length > 500 ||
        (input.amountMinor <= 0 &&
            !(input.kind == 'adjustment' && input.amountMinor < 0)) ||
        input.feeMinor < 0) {
      throw ArgumentError('Invalid transaction');
    }
    bounded(input.amountMinor);
    if (input.date.isAfter(DateTime.now())) {
      throw ArgumentError('Future transactions must remain scheduled');
    }
    if (!allowDuplicate &&
        input.replacesId == null &&
        await possibleDuplicate(input)) {
      throw StateError(
        'Possible duplicate transaction. Confirm to save it again.',
      );
    }
    final id = await db.transaction(() async {
      final wallet = (await db.rows(
        'SELECT * FROM wallets WHERE id=? AND profile_id=? AND archived=0',
        [input.walletId, scope],
      )).single;
      final asset = await account(wallet['account_id'] as String),
          base = await baseCurrency();
      final rate = await exchange(asset.currency.code, base.code, input.date);
      final book = Money(
        input.amountMinor.abs(),
        asset.currency,
      ).convert(base, rate).minor;
      Journal journal;
      final categoryByAccount = <String, String>{};
      if (input.kind == 'transfer' || input.kind == 'saving') {
        final target = (await db.rows(
          'SELECT * FROM wallets WHERE id=? AND profile_id=? AND archived=0',
          [input.targetWalletId, scope],
        )).single;
        final targetAccount = await account(target['account_id'] as String);
        final targetRate = await exchange(
          targetAccount.currency.code,
          base.code,
          input.date,
        );
        final received = asset.currency.code == targetAccount.currency.code
            ? input.amountMinor
            : input.receivedMinor;
        if (received == null || received <= 0) {
          throw ArgumentError(
            'Enter the amount received in the destination currency',
          );
        }
        journal = ledger.transfer(
          source: asset,
          target: targetAccount,
          sentMinor: input.amountMinor,
          receivedMinor: received,
          bookMinor: book,
          sourceClearing: await systemAccount(
            'fx_clearing',
            AccountKind.equity,
            asset.currency.code,
          ),
          targetClearing: await systemAccount(
            'fx_clearing',
            AccountKind.equity,
            targetAccount.currency.code,
          ),
          feeMinor: input.feeMinor,
          feeBookMinor: Money(
            input.feeMinor,
            asset.currency,
          ).convert(base, rate).minor,
          feeAccount: await systemAccount(
            'transfer_fee',
            AccountKind.expense,
            asset.currency.code,
          ),
          sourceRate: rate.storage,
          targetRate: targetRate.storage,
          targetBookMinor: Money(
            received,
            targetAccount.currency,
          ).convert(base, targetRate).minor,
          saving: input.kind == 'saving',
        );
      } else if (input.kind == 'expense' && input.splits.isNotEmpty) {
        if (input.splits.values.fold(0, (a, b) => a + b) != input.amountMinor) {
          throw ArgumentError('Split total must match the transaction');
        }
        final accounts = <LedgerAccount, int>{};
        for (final split in input.splits.entries) {
          await _validateCategory(split.key, 'expense');
          final a = await systemAccount(
            'category:${split.key}',
            AccountKind.expense,
            asset.currency.code,
          );
          accounts[a] = split.value;
          categoryByAccount[a.id] = split.key;
        }
        journal = ledger.splitExpense(asset, accounts, rate, base);
      } else {
        if (![
          'expense',
          'income',
          'refund',
          'adjustment',
        ].contains(input.kind)) {
          throw ArgumentError('Unsupported transaction type');
        }
        final income = input.kind == 'income';
        final cat =
            input.categoryId ??
            await categoryId(
              income ? 'salary' : 'other',
              type: income ? 'income' : 'expense',
            );
        if (input.kind != 'adjustment') {
          await _validateCategory(cat, income ? 'income' : 'expense');
        }
        final counterpart = await systemAccount(
          input.kind == 'adjustment' ? 'adjustment' : 'category:$cat',
          input.kind == 'adjustment'
              ? AccountKind.equity
              : income
              ? AccountKind.income
              : AccountKind.expense,
          asset.currency.code,
        );
        if (input.kind != 'adjustment') categoryByAccount[counterpart.id] = cat;
        final debitAsset =
            income ||
            input.kind == 'refund' ||
            (input.kind == 'adjustment' && input.amountMinor > 0);
        journal = ledger.pair(
          OperationKind.values.byName(input.kind),
          debitAsset ? asset : counterpart,
          debitAsset ? counterpart : asset,
          input.amountMinor.abs(),
          book,
          rate: rate.storage,
        );
      }
      if (input.replacesId != null) {
        final old = await db.rows(
          'SELECT status FROM transactions WHERE id=? AND profile_id=?',
          [input.replacesId, scope],
        );
        if (old.isEmpty || old.single['status'] != 'posted') {
          throw StateError('Only a posted transaction can be revised');
        }
        await db.run(
          "UPDATE transactions SET status='superseded' WHERE id=? AND profile_id=?",
          [input.replacesId, scope],
        );
        await _refreshForTransaction(input.replacesId!);
      }
      final id = await _post(
        journal,
        title: input.title.trim(),
        date: input.date,
        note: input.note,
        memberId: input.memberId,
        categoryByAccount: categoryByAccount,
        metadata: input.toJson(),
        replacesId: input.replacesId,
        importBatchId: input.importBatchId,
        occurrenceId: input.occurrenceId,
      );
      for (final split in input.splits.entries) {
        await db.insert('transaction_splits', {
          'id': newId(),
          'profile_id': scope,
          'transaction_id': id,
          'category_id': split.key,
          'minor': split.value,
        });
      }
      if (input.participants.isNotEmpty) {
        if (!['expense', 'refund'].contains(input.kind) ||
            input.participants.values.any((v) => v <= 0) ||
            input.participants.values.fold(0, (a, b) => bounded(a + b)) !=
                input.amountMinor) {
          throw ArgumentError(
            'Member allocations must match the full expense or refund',
          );
        }
        final parts = input.participants.entries.toList();
        var assigned = 0;
        final totalBook = input.kind == 'refund' ? -book : book;
        for (var index = 0; index < parts.length; index++) {
          final part = parts[index];
          final value = index == parts.length - 1
              ? totalBook - assigned
              : roundRatio(
                  BigInt.from(totalBook) * BigInt.from(part.value),
                  BigInt.from(input.amountMinor),
                );
          assigned += value;
          await db.insert('transaction_participants', {
            'id': newId(),
            'profile_id': scope,
            'transaction_id': id,
            'member_id': part.key,
            'minor': part.value,
            'book_minor': value,
          });
        }
      }
      for (final tagName
          in input.tags
              .map((t) => t.trim())
              .where((t) => t.isNotEmpty)
              .toSet()) {
        if (tagName.length > 50) throw ArgumentError('Tag too long');
        await db.insert('tags', {
          'id': newId(),
          'profile_id': scope,
          'name': tagName,
        }, ignore: true);
        final tag = (await db.rows(
          'SELECT id FROM tags WHERE profile_id=? AND name=?',
          [scope, tagName],
        )).single;
        await db.insert('transaction_tags', {
          'profile_id': scope,
          'transaction_id': id,
          'tag_id': tag['id'],
        });
      }
      if (rememberCategory &&
          input.categoryId != null &&
          ['income', 'expense', 'refund'].contains(input.kind)) {
        final phrase = normalizeText(input.title);
        if (phrase.isNotEmpty) {
          await db.run(
            'INSERT INTO category_rules(id,profile_id,keyword,category_id,priority) VALUES(?,?,?,?,1) ON CONFLICT(profile_id,keyword,priority) DO UPDATE SET category_id=excluded.category_id',
            [newId(), scope, phrase, input.categoryId],
          );
        }
      }
      await _achievements();
      return id;
    });
    changed();
    return id;
  }

  Future<void> _validateCategory(String id, String type) async {
    if ((await db.rows(
      'SELECT id FROM categories WHERE id=? AND profile_id=? AND type=? AND archived=0',
      [id, scope, type],
    )).isEmpty) {
      throw ArgumentError('Choose a valid category');
    }
  }

  Future<String> _post(
    Journal journal, {
    required String title,
    required DateTime date,
    String note = '',
    String? memberId,
    Map<String, String> categoryByAccount = const {},
    DbRow metadata = const {},
    String? replacesId,
    String? importBatchId,
    String? occurrenceId,
  }) async {
    if (date.isAfter(DateTime.now())) {
      throw ArgumentError('Future financial operations must remain scheduled');
    }
    journal.validate();
    journal = await _carryingValues(journal);
    final byAccount = <String, int>{};
    for (final e in journal.entries) {
      byAccount.update(
        e.account.id,
        (v) => bounded(v + e.minor),
        ifAbsent: () => e.minor,
      );
    }
    for (final entry in byAccount.entries) {
      final row = (await db.rows(
        "SELECT minor amount FROM account_balances WHERE account_id=?",
        [entry.key],
      )).single;
      bounded(number(row, 'amount') + entry.value);
    }
    final id = newId(), now = DateTime.now().millisecondsSinceEpoch;
    await db.insert('transactions', {
      'id': id,
      'profile_id': scope,
      'kind': journal.kind.name,
      'title': title,
      'note': note,
      'happened_at': date.millisecondsSinceEpoch,
      'local_date': isoDay(date),
      'created_at': now,
      'member_id': memberId,
      'metadata_json': jsonEncode(metadata),
      'replaces_id': replacesId,
      'import_batch_id': importBatchId,
      'occurrence_id': occurrenceId,
    });
    for (final e in journal.entries) {
      await db.insert('ledger_entries', {
        'id': newId(),
        'profile_id': scope,
        'transaction_id': id,
        'account_id': e.account.id,
        'currency_code': e.account.currency.code,
        'minor': e.minor,
        'book_minor': e.bookMinor,
        'rate_snapshot': e.rateSnapshot,
        'category_id': categoryByAccount[e.account.id],
      });
    }
    await db.run("UPDATE transactions SET status='posted' WHERE id=?", [id]);
    await _refreshDay(isoDay(date));
    await audit(
      'transaction',
      id,
      replacesId == null ? 'created' : 'revised',
      data: {if (replacesId != null) 'replaces': replacesId},
    );
    return id;
  }

  /// Settle asset/liability carrying amounts exactly. When a foreign-currency
  /// position reaches zero, its book balance also reaches zero. The balancing
  /// valuation posting is equity, so transfers do not inflate cash-flow totals.
  Future<Journal> _carryingValues(Journal original) async {
    final entries = [...original.entries];
    var valuation = 0;
    final ids = entries
        .where(
          (e) =>
              e.account.kind == AccountKind.asset ||
              e.account.kind == AccountKind.liability,
        )
        .map((e) => e.account.id)
        .toSet();
    for (final id in ids) {
      final current = (await db.rows(
        "SELECT minor native,book_minor book FROM account_balances WHERE account_id=?",
        [id],
      )).single;
      final n = number(current, 'native'), b = number(current, 'book');
      final positions = <int>[
        for (var i = 0; i < entries.length; i++)
          if (entries[i].account.id == id) i,
      ];
      final delta = positions.fold(0, (sum, i) => sum + entries[i].minor);
      final oldBook = positions.fold(0, (sum, i) => sum + entries[i].bookMinor);
      if (n == 0 ||
          delta == 0 ||
          n.sign == delta.sign ||
          positions.any((i) => entries[i].minor.sign != delta.sign)) {
        continue;
      }
      final reduction = delta.abs().clamp(0, n.abs());
      final carrying = reduction == n.abs()
          ? b.abs()
          : roundRatio(
              BigInt.from(b.abs()) * BigInt.from(reduction),
              BigInt.from(n.abs()),
            );
      final excess = delta.abs() - reduction;
      final extraBook = excess == 0
          ? 0
          : roundRatio(
              BigInt.from(oldBook.abs()) * BigInt.from(excess),
              BigInt.from(delta.abs()),
            );
      final newBook = delta.sign * bounded(carrying + extraBook);
      var assigned = 0;
      for (var i = 0; i < positions.length; i++) {
        final position = positions[i], entry = entries[position];
        final value = i == positions.length - 1
            ? newBook - assigned
            : roundRatio(
                BigInt.from(newBook) * BigInt.from(entry.minor.abs()),
                BigInt.from(delta.abs()),
              );
        assigned += value;
        entries[position] = Posting(
          entry.account,
          entry.minor,
          value,
          rateSnapshot: entry.rateSnapshot,
        );
      }
      valuation = bounded(valuation + oldBook - newBook);
    }
    if (valuation != 0) {
      entries.add(
        Posting(
          await systemAccount(
            'fx_valuation',
            AccountKind.equity,
            (await baseCurrency()).code,
          ),
          0,
          valuation,
        ),
      );
    }
    return Journal(original.profileId, original.kind, entries);
  }

  Future<bool> possibleDuplicate(TransactionInput i) async {
    final rows = await db.rows(
      '''SELECT t.id FROM transactions t INDEXED BY tx_duplicate_and_count
      WHERE t.profile_id=? AND t.status='posted' AND t.kind=? AND t.title=? COLLATE NOCASE AND t.local_date=?
      AND EXISTS(SELECT 1 FROM ledger_entries e JOIN wallets w ON w.account_id=e.account_id WHERE e.transaction_id=t.id AND abs(e.minor)=? AND w.id=?) LIMIT 1''',
      [
        scope,
        i.kind,
        i.title.trim(),
        isoDay(i.date),
        i.amountMinor.abs(),
        i.walletId,
      ],
    );
    return rows.isNotEmpty;
  }

  Future<void> audit(
    String type,
    String id,
    String action, {
    DbRow data = const {},
  }) => db.insert('audit_logs', {
    'id': newId(),
    'profile_id': profileId,
    'entity_type': type,
    'entity_id': id,
    'action': action,
    'created_at': DateTime.now().millisecondsSinceEpoch,
    'data_json': jsonEncode(data),
  });
  Future<void> _refreshForTransaction(String id) async {
    final r = (await db.rows(
      'SELECT local_date FROM transactions WHERE id=? AND profile_id=?',
      [id, scope],
    )).single;
    await _refreshDay(r['local_date'] as String);
  }

  Future<void> _refreshDay(String day) async {
    final r = (await db.rows(
      '''SELECT coalesce(sum(CASE WHEN a.kind='income' THEN -e.book_minor ELSE 0 END),0) income,
      coalesce(sum(CASE WHEN a.kind='expense' THEN e.book_minor ELSE 0 END),0) expense
      FROM ledger_entries e JOIN accounts a ON a.id=e.account_id JOIN transactions t ON t.id=e.transaction_id
      WHERE t.profile_id=? AND t.status='posted' AND t.local_date=?''',
      [scope, day],
    )).single;
    await db.run(
      'INSERT INTO daily_summaries(profile_id,local_date,income_minor,expense_minor) VALUES(?,?,?,?) ON CONFLICT(profile_id,local_date) DO UPDATE SET income_minor=excluded.income_minor,expense_minor=excluded.expense_minor',
      [scope, day, r['income'], r['expense']],
    );
    await db.run(
      '''INSERT INTO monthly_summaries(profile_id,month,income_minor,expense_minor)
      SELECT ?,?,coalesce(sum(income_minor),0),coalesce(sum(expense_minor),0) FROM daily_summaries WHERE profile_id=? AND substr(local_date,1,7)=?
      ON CONFLICT(profile_id,month) DO UPDATE SET income_minor=excluded.income_minor,expense_minor=excluded.expense_minor''',
      [scope, day.substring(0, 7), scope, day.substring(0, 7)],
    );
  }

  Future<void> rebuildSummaries() async {
    await db.transaction(() async {
      await db.run(
        "UPDATE account_balances SET minor=(SELECT coalesce(sum(e.minor),0) FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id WHERE e.account_id=account_balances.account_id AND t.status='posted'),book_minor=(SELECT coalesce(sum(e.book_minor),0) FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id WHERE e.account_id=account_balances.account_id AND t.status='posted') WHERE profile_id=?",
        [scope],
      );
      await db.run('DELETE FROM daily_summaries WHERE profile_id=?', [scope]);
      await db.run('DELETE FROM monthly_summaries WHERE profile_id=?', [scope]);
      final days = await db.rows(
        'SELECT DISTINCT local_date FROM transactions WHERE profile_id=?',
        [scope],
      );
      for (final day in days) {
        await _refreshDay(day['local_date'] as String);
      }
    });
    changed();
  }

  Future<void> setTransactionStatus(
    List<String> ids, {
    required bool restore,
  }) async {
    await db.transaction(() async {
      for (final id in ids) {
        final old = (await db.rows(
          'SELECT * FROM transactions WHERE id=? AND profile_id=?',
          [id, scope],
        )).single;
        if (restore && old['status'] != 'void') {
          throw StateError('Only cancelled transactions can be restored');
        }
        if (!restore && old['status'] != 'posted') continue;
        if (restore && old['replaces_id'] != null) {
          final siblings = await db.rows(
            "SELECT id FROM transactions WHERE replaces_id=? AND status='posted'",
            [old['replaces_id']],
          );
          if (siblings.isNotEmpty) {
            throw StateError('An active revision already exists');
          }
        }
        await db.run(
          'UPDATE transactions SET status=? WHERE id=? AND profile_id=?',
          [restore ? 'posted' : 'void', id, scope],
        );
        await _refreshForTransaction(id);
        await audit('transaction', id, restore ? 'restored' : 'cancelled');
      }
      final debts = await records('debts');
      for (final debt in debts) {
        final remaining = await debtRemaining(debt);
        if (remaining < 0 || remaining > number(debt, 'principal_minor')) {
          throw StateError('Cancel dependent debt payments first');
        }
      }
      for (final loan in await records('loans')) {
        final remaining = await loanRemaining(loan);
        if (remaining < 0 || remaining > number(loan, 'principal_minor')) {
          throw StateError('Cancel dependent loan payments first');
        }
      }
    });
    changed();
  }

  Future<List<DbRow>> transactions({
    String query = '',
    String? kind,
    String? walletId,
    String? categoryId,
    String? tag,
    DateTime? from,
    DateTime? to,
    String? cursorId,
    int? cursorTime,
    int limit = 60,
    bool cancelled = false,
    int? minMinor,
    int? maxAmount,
    bool oldestFirst = false,
    bool favorites = false,
  }) async {
    final args = <Object?>[scope, cancelled ? 'void' : 'posted'];
    final where = <String>['t.profile_id=?', 't.status=?'];
    if (favorites) where.add('t.favorite=1');
    if (query.isNotEmpty) {
      where.add("(t.title LIKE ? ESCAPE '\\' OR t.note LIKE ? ESCAPE '\\')");
      final safe = query
          .replaceAll('\\', '\\\\')
          .replaceAll('%', '\\%')
          .replaceAll('_', '\\_');
      args.addAll(['%$safe%', '%$safe%']);
    }
    if (kind != null) {
      where.add('t.kind=?');
      args.add(kind);
    }
    if (from != null) {
      where.add('t.local_date>=?');
      args.add(isoDay(from));
    }
    if (to != null) {
      where.add('t.local_date<=?');
      args.add(isoDay(to));
    }
    if (walletId != null) {
      where.add(
        'EXISTS(SELECT 1 FROM ledger_entries ee JOIN wallets ww ON ww.account_id=ee.account_id WHERE ee.transaction_id=t.id AND ww.id=?)',
      );
      args.add(walletId);
    }
    if (categoryId != null) {
      final family = await categoryFamily(categoryId);
      where.add(
        "EXISTS(SELECT 1 FROM ledger_entries ee WHERE ee.transaction_id=t.id AND coalesce((SELECT value FROM settings WHERE scope=t.profile_id AND key='category_merge.'||ee.category_id),ee.category_id) IN (${List.filled(family.length, '?').join(',')}))",
      );
      args.addAll(family);
    }
    if (tag != null) {
      where.add(
        'EXISTS(SELECT 1 FROM transaction_tags tt JOIN tags tg ON tg.id=tt.tag_id WHERE tt.transaction_id=t.id AND tg.name=?)',
      );
      args.add(tag);
    }
    if (cursorTime != null && cursorId != null) {
      where.add(
        '(t.happened_at${oldestFirst ? ">" : "<"}? OR (t.happened_at=? AND t.id${oldestFirst ? ">" : "<"}?))',
      );
      args.addAll([cursorTime, cursorTime, cursorId]);
    }
    const sourceAmount =
        "coalesce(abs(json_extract(t.metadata_json,'\$.amountMinor')),(SELECT coalesce(max(abs(ee.minor)),0) FROM ledger_entries ee JOIN wallets ww ON ww.account_id=ee.account_id WHERE ee.transaction_id=t.id))";
    if (minMinor != null) {
      where.add('$sourceAmount>=?');
      args.add(minMinor);
    }
    if (maxAmount != null) {
      where.add('$sourceAmount<=?');
      args.add(maxAmount);
    }
    return db.rows(
      '''SELECT t.*, coalesce(abs(json_extract(t.metadata_json,'\$.amountMinor')),(SELECT coalesce(max(abs(ee.minor)),0) FROM ledger_entries ee JOIN wallets ww ON ww.account_id=ee.account_id WHERE ee.transaction_id=t.id)) amount_minor,
      coalesce((SELECT currency_code FROM wallets WHERE id=json_extract(t.metadata_json,'\$.walletId') AND profile_id=t.profile_id),(SELECT ee.currency_code FROM ledger_entries ee JOIN wallets ww ON ww.account_id=ee.account_id WHERE ee.transaction_id=t.id LIMIT 1)) currency_code,
      coalesce((SELECT c.decimals FROM wallets ww JOIN currencies c ON c.code=ww.currency_code WHERE ww.id=json_extract(t.metadata_json,'\$.walletId') AND ww.profile_id=t.profile_id),(SELECT c.decimals FROM ledger_entries ee JOIN wallets ww ON ww.account_id=ee.account_id JOIN currencies c ON c.code=ee.currency_code WHERE ee.transaction_id=t.id LIMIT 1)) currency_decimals,
      (SELECT c.name FROM ledger_entries ee LEFT JOIN settings ca ON ca.scope=t.profile_id AND ca.key='category_merge.'||ee.category_id JOIN categories c ON c.id=coalesce(ca.value,ee.category_id) WHERE ee.transaction_id=t.id LIMIT 1) category_name,
      (SELECT c.color FROM ledger_entries ee LEFT JOIN settings ca ON ca.scope=t.profile_id AND ca.key='category_merge.'||ee.category_id JOIN categories c ON c.id=coalesce(ca.value,ee.category_id) WHERE ee.transaction_id=t.id LIMIT 1) category_color
      FROM transactions t WHERE ${where.join(' AND ')} ORDER BY t.happened_at ${oldestFirst ? 'ASC' : 'DESC'},t.id ${oldestFirst ? 'ASC' : 'DESC'} LIMIT ?''',
      [...args, limit.clamp(1, 100000)],
    );
  }

  Future<List<DbRow>> transactionHistory(String id) => db.rows(
    '''WITH RECURSIVE family(id) AS (
    SELECT id FROM transactions WHERE id=? AND profile_id=?
    UNION SELECT t.replaces_id FROM transactions t JOIN family f ON f.id=t.id WHERE t.profile_id=? AND t.replaces_id IS NOT NULL
    UNION SELECT t.id FROM transactions t JOIN family f ON t.replaces_id=f.id WHERE t.profile_id=?
  ) SELECT t.* FROM transactions t JOIN family f ON f.id=t.id ORDER BY t.created_at DESC,t.id DESC''',
    [id, scope, scope, scope],
  );

  Stream<DbRow> iterateTransactions({
    DateTime? from,
    DateTime? to,
    String? walletId,
    String? categoryId,
  }) async* {
    final active = scope;
    String? cursor;
    int? stamp;
    var count = 0;
    while (true) {
      if (scope != active) throw StateError('Profile changed during export');
      final rows = await transactions(
        from: from,
        to: to,
        walletId: walletId,
        categoryId: categoryId,
        cursorId: cursor,
        cursorTime: stamp,
        limit: 1000,
      );
      if (rows.isEmpty) break;
      for (final row in rows) {
        if (++count > 1000000) {
          throw StateError(
            'Choose a shorter period: export limit is 1,000,000 entries',
          );
        }
        yield row;
      }
      cursor = rows.last['id'] as String;
      stamp = number(rows.last, 'happened_at');
    }
  }

  Future<DbRow> totals(DateTime from, DateTime to) async {
    final data = (await db.rows(
      'SELECT coalesce(sum(income_minor),0) income,coalesce(sum(expense_minor),0) expense FROM daily_summaries WHERE profile_id=? AND local_date BETWEEN ? AND ?',
      [scope, isoDay(from), isoDay(to)],
    )).single;
    bounded(number(data, 'income'));
    bounded(number(data, 'expense'));
    return {
      ...data,
      'net': const FinanceEngine().cashFlow(
        number(data, 'income'),
        number(data, 'expense'),
      ),
    };
  }

  Future<List<DbRow>> flows(DateTime from, DateTime to) => db.rows(
    'SELECT * FROM daily_summaries WHERE profile_id=? AND local_date BETWEEN ? AND ? ORDER BY local_date',
    [scope, isoDay(from), isoDay(to)],
  );
  Future<int?> financialHealth() async {
    final item = await profile(),
        since = DateTime.fromMillisecondsSinceEpoch(number(item, 'created_at'));
    final today = DateTime.now(),
        from = today.subtract(const Duration(days: 89));
    final data = await totals(from, today), history = await flows(from, today);
    if (history
            .where(
              (f) =>
                  number(f, 'income_minor') != 0 ||
                  number(f, 'expense_minor') != 0,
            )
            .length <
        30) {
      return null;
    }
    var overdue = 0;
    for (final debt in await records('debts')) {
      if ((debt['due_date'] as String).compareTo(isoDay(today)) < 0 &&
          await debtRemaining(debt) > 0) {
        overdue++;
      }
    }
    overdue += number(
      (await db.rows(
        "SELECT count(*) n FROM loan_schedules s LEFT JOIN transactions t ON t.id=s.transaction_id WHERE s.profile_id=? AND s.due_date<? AND (t.status IS NULL OR t.status<>'posted')",
        [scope, isoDay(today)],
      )).single,
      'n',
    );
    try {
      return const FinanceEngine().healthScore(
        observedDays: civil(today).difference(civil(since)).inDays + 1,
        income: number(data, 'income'),
        expense: number(data, 'expense'),
        liquidAssets: await totalBalance(),
        overdueCount: overdue,
      );
    } on MissingRate {
      return null;
    }
  }

  Future<DbRow> debtOverview() async {
    final base = await baseCurrency();
    var borrowed = 0, lent = 0;
    for (final row in await db.rows(
      "SELECT a.currency_code,a.kind,a.system_key,b.minor amount FROM accounts a JOIN account_balances b ON b.account_id=a.id WHERE a.profile_id=? AND (a.kind='liability' OR a.system_key LIKE 'debt:%')",
      [scope],
    )) {
      final value = number(row, 'amount');
      if (value == 0) continue;
      final converted =
          Money(value, await currency(row['currency_code'] as String))
              .convert(
                base,
                await exchange(
                  row['currency_code'] as String,
                  base.code,
                  DateTime.now(),
                ),
              )
              .minor;
      if (row['kind'] == 'liability') {
        borrowed = bounded(borrowed - converted);
      } else {
        lent = bounded(lent + converted);
      }
    }
    return {'borrowed': borrowed, 'lent': lent};
  }

  Future<DbRow> extendedAnalytics(DateTime from, DateTime to) async {
    final stats = await categoryStats(from, to);
    final sources = await db.rows(
      "SELECT coalesce(c.name,a.name) name,sum(-e.book_minor) amount FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id JOIN accounts a ON a.id=e.account_id LEFT JOIN categories c ON c.id=e.category_id WHERE e.profile_id=? AND t.status='posted' AND a.kind='income' AND t.local_date BETWEEN ? AND ? GROUP BY a.id ORDER BY amount DESC",
      [scope, isoDay(from), isoDay(to)],
    );
    final largest = await db.rows(
      "SELECT t.id,t.title,t.local_date,sum(e.book_minor) amount FROM transactions t JOIN ledger_entries e ON e.transaction_id=t.id JOIN accounts a ON a.id=e.account_id WHERE t.profile_id=? AND t.status='posted' AND a.kind='expense' AND t.local_date BETWEEN ? AND ? GROUP BY t.id HAVING amount>0 ORDER BY amount DESC LIMIT 5",
      [scope, isoDay(from), isoDay(to)],
    );
    final wallets = await db.rows(
      "SELECT w.id,w.name,coalesce(sum((SELECT sum(ee.book_minor) FROM ledger_entries ee JOIN accounts aa ON aa.id=ee.account_id WHERE ee.transaction_id=t.id AND aa.kind='expense')),0) amount FROM transactions t JOIN wallets w ON w.id=json_extract(t.metadata_json,'\$.walletId') WHERE t.profile_id=? AND t.status='posted' AND t.local_date BETWEEN ? AND ? GROUP BY w.id HAVING amount<>0 ORDER BY amount DESC",
      [scope, isoDay(from), isoDay(to)],
    );
    final samples = await transactions(
      from: from.subtract(const Duration(days: 90)),
      to: to,
      kind: 'expense',
      limit: 5001,
    );
    final repeats = samples.length > 5000
        ? <RepeatedExpense>[]
        : const FrequencyEngine().detect(
            samples
                .map(
                  (r) => ExpenseSample(
                    r['title'] as String,
                    r['currency_code'] as String,
                    number(r, 'amount_minor'),
                    DateTime.parse(r['local_date'] as String),
                    decimals: r['currency_decimals'] as int? ?? 2,
                  ),
                )
                .toList(),
          );
    return {
      'sources': sources,
      'largest': largest,
      'wallets': wallets,
      'essential': stats
          .where((s) => s['essential'] == 1)
          .fold(0, (sum, s) => bounded(sum + number(s, 'amount'))),
      'optional': stats
          .where((s) => s['essential'] == 0)
          .fold(0, (sum, s) => bounded(sum + number(s, 'amount'))),
      'unclassified': stats
          .where((s) => s['essential'] == null)
          .fold(0, (sum, s) => bounded(sum + number(s, 'amount'))),
      'repeated': repeats,
      'frequencyLimited': samples.length > 5000,
    };
  }

  Future<List<DbRow>> subscriptionTotals() => db.rows(
    'SELECT s.frequency,w.currency_code,c.decimals,sum(s.amount_minor) amount FROM subscriptions s JOIN wallets w ON w.id=s.wallet_id JOIN currencies c ON c.code=w.currency_code WHERE s.profile_id=? AND s.active=1 GROUP BY s.frequency,w.currency_code ORDER BY s.frequency,w.currency_code',
    [scope],
  );

  Future<int> netWorth() async {
    final balances = await db.rows(
      "SELECT a.currency_code,sum(b.minor) amount FROM account_balances b JOIN accounts a ON a.id=b.account_id WHERE a.profile_id=? AND a.kind IN ('asset','liability') GROUP BY a.currency_code",
      [scope],
    );
    final base = await baseCurrency();
    var total = 0;
    for (final row in balances) {
      final amount = number(row, 'amount');
      if (amount == 0) continue;
      final cur = await currency(row['currency_code'] as String);
      total = bounded(
        total +
            Money(amount, cur)
                .convert(
                  base,
                  await exchange(cur.code, base.code, DateTime.now()),
                )
                .minor,
      );
    }
    return total;
  }

  Future<int> totalBalance() async {
    var total = 0;
    final base = await baseCurrency();
    for (final wallet in await wallets(archived: true)) {
      if (wallet['included'] == 0) continue;
      if (number(wallet, 'balance') == 0) continue;
      final cur = await currency(wallet['currency_code'] as String);
      total = bounded(
        total +
            Money(number(wallet, 'balance'), cur)
                .convert(
                  base,
                  await exchange(cur.code, base.code, DateTime.now()),
                )
                .minor,
      );
    }
    return total;
  }

  Future<List<DbRow>> categoryStats(DateTime from, DateTime to) => db.rows(
    '''SELECT c.id,c.name,c.color,c.essential,sum(e.book_minor) amount FROM ledger_entries e
    JOIN transactions t ON t.id=e.transaction_id JOIN accounts a ON a.id=e.account_id LEFT JOIN settings ca ON ca.scope=t.profile_id AND ca.key='category_merge.'||e.category_id LEFT JOIN categories c ON c.id=coalesce(ca.value,e.category_id)
    WHERE t.profile_id=? AND t.status='posted' AND a.kind='expense' AND t.local_date BETWEEN ? AND ? GROUP BY c.id ORDER BY amount DESC''',
    [scope, isoDay(from), isoDay(to)],
  );
  Future<int> memberSpent(
    String member,
    DateTime from,
    DateTime to, {
    String? excludeTransaction,
  }) async {
    final direct = number(
      (await db.rows(
        "SELECT coalesce(sum(e.book_minor),0) amount FROM transactions t JOIN ledger_entries e ON e.transaction_id=t.id JOIN accounts a ON a.id=e.account_id WHERE t.profile_id=? AND t.member_id=? AND t.status='posted' AND a.kind='expense' AND t.local_date BETWEEN ? AND ? AND (? IS NULL OR t.id<>?) AND NOT EXISTS(SELECT 1 FROM transaction_participants p WHERE p.transaction_id=t.id)",
        [
          scope,
          member,
          isoDay(from),
          isoDay(to),
          excludeTransaction,
          excludeTransaction,
        ],
      )).single,
      'amount',
    );
    final split = number(
      (await db.rows(
        "SELECT coalesce(sum(p.book_minor),0) amount FROM transaction_participants p JOIN transactions t ON t.id=p.transaction_id WHERE p.profile_id=? AND p.member_id=? AND t.status='posted' AND t.local_date BETWEEN ? AND ? AND (? IS NULL OR t.id<>?)",
        [
          scope,
          member,
          isoDay(from),
          isoDay(to),
          excludeTransaction,
          excludeTransaction,
        ],
      )).single,
      'amount',
    );
    return bounded(direct + split);
  }

  Future<List<DbRow>> records(String table, {String orderBy = 'id'}) {
    if (!profileTables.contains(table) ||
        !RegExp(r'^[a-z_]+(?: DESC)?$').hasMatch(orderBy)) {
      throw ArgumentError('Unknown module');
    }
    return db.rows(
      'SELECT * FROM $table WHERE profile_id=? ORDER BY $orderBy',
      [scope],
    );
  }

  static const profileTables = {
    'profile_members',
    'categories',
    'category_rules',
    'budgets',
    'budget_periods',
    'savings_goals',
    'savings_contributions',
    'debts',
    'debt_payments',
    'loans',
    'loan_schedules',
    'subscriptions',
    'subscription_prices',
    'recurring_rules',
    'recurring_occurrences',
    'reminders',
    'attachments',
    'receipt_items',
    'achievements',
    'challenges',
    'import_batches',
    'audit_logs',
    'transaction_templates',
    'transaction_participants',
    'exchange_rates',
    'tags',
    'saved_filters',
    'search_history',
  };
  Future<String> addRecord(String table, Map<String, Object?> fields) async {
    if (!profileTables.contains(table)) throw ArgumentError('Unknown module');
    final id = fields['id'] as String? ?? newId();
    if (fields.containsKey('profile_id')) {
      throw ArgumentError('Profile is assigned by the repository');
    }
    if (table == 'categories') {
      await validateCategoryParent(
        id,
        fields['parent_id'] as String?,
        fields['type'] as String,
      );
    }
    await db.insert(table, {'id': id, 'profile_id': scope, ...fields});
    changed();
    return id;
  }

  Future<void> updateRecord(
    String table,
    String id,
    Map<String, Object?> fields,
  ) async {
    if (!profileTables.contains(table) &&
        table != 'wallets' &&
        table != 'profiles') {
      throw ArgumentError('Unknown module');
    }
    if (fields.keys.any(
      (k) => ['id', 'profile_id', 'account_id', 'currency_code'].contains(k),
    )) {
      throw ArgumentError('Immutable field');
    }
    if (table == 'categories') {
      final existing = (await db.rows(
        'SELECT * FROM categories WHERE id=? AND profile_id=?',
        [id, scope],
      )).single;
      if (fields.containsKey('type') && fields['type'] != existing['type']) {
        throw ArgumentError('Create a category to change its financial type');
      }
      await validateCategoryParent(
        id,
        fields.containsKey('parent_id')
            ? fields['parent_id'] as String?
            : existing['parent_id'] as String?,
        existing['type'] as String,
      );
    }
    await db.updateRow(table, id, scope, fields);
    await audit(table, id, 'updated');
    changed();
  }

  Future<String> suggestedCategoryIcon(String name) async {
    final match = (await categoryEngine()).classify(name),
        id = match.categoryId;
    if (id == null) return 'other';
    final rows = await db.rows(
      'SELECT icon FROM categories WHERE profile_id=? AND id=?',
      [scope, id],
    );
    return rows.isNotEmpty
        ? rows.single['icon'] as String
        : CategoryEngine.words.containsKey(id)
        ? id
        : 'other';
  }

  Future<DbRow> financialRecords() async {
    final income = number(
      (await db.rows(
        'SELECT coalesce(max(income_minor),0) amount FROM monthly_summaries WHERE profile_id=?',
        [scope],
      )).single,
      'amount',
    );
    final contribution = number(
      (await db.rows(
        "SELECT coalesce(max(c.minor),0) amount FROM savings_contributions c JOIN transactions t ON t.id=c.transaction_id WHERE c.profile_id=? AND t.status='posted'",
        [scope],
      )).single,
      'amount',
    );
    final savings = number(
      (await db.rows(
        "WITH daily AS (SELECT t.local_date,sum(e.book_minor) delta FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id JOIN wallets w ON w.account_id=e.account_id WHERE e.profile_id=? AND t.status='posted' AND w.type='savings' GROUP BY t.local_date), history AS (SELECT sum(delta) OVER(ORDER BY local_date ROWS UNBOUNDED PRECEDING) balance FROM daily) SELECT coalesce(max(balance),0) amount FROM history",
        [scope],
      )).single,
      'amount',
    );
    final dates = await db.rows(
      "SELECT substr(s.key,9) date FROM settings s WHERE s.scope=? AND s.key LIKE 'checkin.%' AND s.value='true' AND substr(s.key,9)<=? ORDER BY date",
      [scope, isoDay(DateTime.now())],
    );
    return {
      'bestMonthIncome': income,
      'peakSavings': savings,
      'largestContribution': contribution,
      'longestCheckInStreak': const HabitEngine().longestStreak(
        dates
            .map((r) => DateTime.tryParse(r['date'] as String))
            .whereType<DateTime>()
            .toList(),
      ),
      'currency': await baseCurrency(),
    };
  }

  Future<void> validateCategoryParent(
    String id,
    String? parent,
    String type,
  ) async {
    final categories = await records('categories');
    if (parent != null &&
        !categories.any(
          (c) => c['id'] == parent && c['type'] == type && c['archived'] == 0,
        )) {
      throw ArgumentError('Choose a parent of the same type');
    }
    CategoryEngine.validateHierarchy(
      {
        for (final c in categories)
          c['id'] as String: c['parent_id'] as String?,
      },
      id,
      parent,
    );
  }

  Future<List<String>> categoryFamily(String root) async {
    final rows = await records('categories'), found = <String>{root};
    var changed = true;
    while (changed) {
      changed = false;
      for (final row in rows) {
        if (found.contains(row['parent_id']) &&
            found.add(row['id'] as String)) {
          changed = true;
        }
      }
    }
    return found.toList();
  }

  Future<void> mergeCategories(String source, String target) async {
    if (source == target) {
      throw ArgumentError('Choose two different categories');
    }
    await db.transaction(() async {
      final rows = await db.rows(
        'SELECT * FROM categories WHERE id IN (?,?) AND profile_id=?',
        [source, target, scope],
      );
      if (rows.length != 2 || rows[0]['type'] != rows[1]['type']) {
        throw ArgumentError('Category types must match');
      }
      await validateCategoryParent(
        source,
        target,
        rows.first['type'] as String,
      );
      await db.run(
        'UPDATE categories SET parent_id=? WHERE parent_id=? AND profile_id=?',
        [target, source, scope],
      );
      // Financial ledger postings remain immutable; presentation maps this archived
      // category to the target through an explicit merge relation in settings.
      await db.run(
        "UPDATE settings SET value=? WHERE scope=? AND key LIKE 'category_merge.%' AND value=?",
        [target, scope, source],
      );
      await setSetting('category_merge.$source', target);
      await db.run(
        'UPDATE categories SET archived=1 WHERE id=? AND profile_id=?',
        [source, scope],
      );
      await db.run(
        'UPDATE category_rules SET category_id=? WHERE category_id=? AND profile_id=?',
        [target, source, scope],
      );
      await audit('category', source, 'merged', data: {'target': target});
    });
    changed();
  }

  Future<ChallengeProgress> challengeStatus(
    DbRow row, {
    DateTime? today,
  }) async {
    final saved = number(
      (await db.rows(
        "SELECT coalesce(sum(c.minor),0) amount FROM savings_contributions c JOIN transactions t ON t.id=c.transaction_id WHERE c.profile_id=? AND t.status='posted' AND t.local_date BETWEEN ? AND ?",
        [scope, row['start_date'], row['end_date']],
      )).single,
      'amount',
    );
    return const HabitEngine().challenge(
      netSaved: saved,
      target: number(row, 'goal_minor'),
      start: DateTime.parse(row['start_date'] as String),
      end: DateTime.parse(row['end_date'] as String),
      today: today ?? DateTime.now(),
    );
  }

  Future<void> checkIn(DateTime day) async {
    if (civil(day).isAfter(civil(DateTime.now()))) {
      throw ArgumentError('A future day cannot be confirmed');
    }
    await setSetting('checkin.${isoDay(day)}', 'true');
  }

  Future<DbRow> habitSummary() async {
    final count = number(
      (await db.rows(
        "SELECT count(*) n FROM transactions WHERE profile_id=? AND status='posted' AND kind NOT IN ('opening','adjustment')",
        [scope],
      )).single,
      'n',
    );
    final noExpense = number(
      (await db.rows(
        "SELECT count(*) n FROM settings s WHERE s.scope=? AND s.key LIKE 'checkin.%' AND s.value='true' AND substr(s.key,9)<=? AND NOT EXISTS(SELECT 1 FROM transactions t JOIN ledger_entries e ON e.transaction_id=t.id JOIN accounts a ON a.id=e.account_id WHERE t.profile_id=s.scope AND t.status='posted' AND t.local_date=substr(s.key,9) AND a.kind='expense' AND e.book_minor>0)",
        [scope, isoDay(DateTime.now())],
      )).single,
      'n',
    );
    final savings = number(
      (await db.rows(
        "SELECT coalesce(sum(c.minor),0) amount FROM savings_contributions c JOIN transactions t ON t.id=c.transaction_id WHERE c.profile_id=? AND t.status='posted'",
        [scope],
      )).single,
      'amount',
    );
    final lessons = number(
      (await db.rows(
        "SELECT count(*) n FROM settings WHERE scope=? AND key LIKE 'lesson.%' AND value='read'",
        [scope],
      )).single,
      'n',
    );
    final budgets = (await db.rows(
      'SELECT count(*) total,sum(CASE WHEN spent_minor<=limit_minor THEN 1 ELSE 0 END) met FROM budget_periods WHERE profile_id=? AND end_date<? AND limit_minor>0',
      [scope, isoDay(DateTime.now())],
    )).single;
    return {
      'level': const HabitEngine().level(count),
      'transactions': count,
      'noExpenseDays': noExpense,
      'saved': savings,
      'lessons': lessons,
      'budgets': number(budgets, 'total'),
      'budgetsMet': number(budgets, 'met'),
    };
  }

  Future<void> refreshAchievements() async {
    if (await setting('gamification') == 'false') return;
    await _achievements(force: true);
    final summary = await habitSummary(), keys = <String>[];
    if (number(summary, 'saved') > 0) keys.add('first_savings');
    if (number(summary, 'lessons') >= 6) keys.add('lessons_complete');
    if (number(summary, 'budgetsMet') > 0) keys.add('budget_met');
    for (final goal in await records('savings_goals')) {
      if (await goalBalance(goal) >= number(goal, 'target_minor')) {
        keys.add('goal_complete');
      }
    }
    for (final challenge in await records('challenges')) {
      final progress = await challengeStatus(challenge);
      await db.updateRow('challenges', challenge['id'] as String, scope, {
        'completed': progress.completed ? 1 : 0,
      });
      if (progress.completed) keys.add('challenge_${progress.totalDays}');
    }
    for (final key in keys.toSet()) {
      await db.insert('achievements', {
        'id': newId(),
        'profile_id': scope,
        'achievement_key': key,
        'unlocked_at': DateTime.now().millisecondsSinceEpoch,
      }, ignore: true);
    }
  }

  Future<void> _achievements({bool force = false}) async {
    if (!force && Zone.current[_batchZoneKey] != null) return;
    if (await setting('gamification') == 'false') return;
    final count = number(
      (await db.rows(
        "SELECT count(*) n FROM transactions WHERE profile_id=? AND status='posted' AND kind<>'opening'",
        [scope],
      )).single,
      'n',
    );
    for (final milestone in [1, 10, 100, 1000]) {
      if (count >= milestone) {
        await db.insert('achievements', {
          'id': newId(),
          'profile_id': scope,
          'achievement_key': 'transactions_$milestone',
          'unlocked_at': DateTime.now().millisecondsSinceEpoch,
        }, ignore: true);
      }
    }
  }

  Future<void> dispose() async {
    await changes.close();
    await db.close();
  }
}
