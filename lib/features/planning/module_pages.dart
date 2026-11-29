import 'dart:convert';
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../core/database/repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/design_system.dart';
import '../../core/widgets/components.dart';
import 'calculator_page.dart';

const moduleTables = {
  'budgets': 'budgets',
  'savings': 'savings_goals',
  'debts': 'debts',
  'credits': 'loans',
  'subscriptions': 'subscriptions',
  'categories': 'categories',
  'recurring': 'recurring_rules',
  'currencies': 'exchange_rates',
  'members': 'profile_members',
  'achievements': 'achievements',
  'reminders': 'reminders',
  'templates': 'transaction_templates',
};

class ModulePage extends ConsumerStatefulWidget {
  final String module;
  const ModulePage({super.key, required this.module});
  @override
  ConsumerState<ModulePage> createState() => _ModulePageState();
}

class _ModulePageState extends ConsumerState<ModulePage> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? selectedDay;
  bool calendarWeek = false;
  String get module => widget.module;
  Future<void> addCurrency() async {
    final fields = await recordForm(context, 'currencies', [
      const FieldSpec('code', 'currencies'),
      const FieldSpec('name', 'name'),
      const FieldSpec(
        'decimals',
        'decimalPlaces',
        kind: 'number',
        initial: '2',
      ),
    ]);
    if (fields == null) return;
    final code = (fields['code'] as String).toUpperCase(),
        decimals = int.parse(fields['decimals'] as String);
    if (!RegExp(r'^[A-Z]{3,8}$').hasMatch(code) ||
        decimals < 0 ||
        decimals > 6) {
      throw ArgumentError('Currency code: 3–8 letters; decimal places: 0–6');
    }
    await repo.db.insert('currencies', {
      'code': code,
      'name': fields['name'],
      'decimals': decimals,
    });
    repo.changed();
  }

  MizonRepository get repo => ref.read(repositoryProvider);
  Future<List<DbRow>> load() async {
    if (module == 'wallets') return repo.wallets(archived: true);
    if (module == 'profiles') return repo.listProfiles();
    if (module == 'categories') return repo.categories(archived: true);
    if (module == 'calendar') {
      final anchor = civil(selectedDay ?? month),
          first = ref.read(formatPreferencesProvider)['week_start'] == 'sunday'
              ? 7
              : 1;
      final weekStart = anchor.subtract(
        Duration(days: (anchor.weekday - first + 7) % 7),
      );
      return repo.calendarEvents(
        calendarWeek ? weekStart : month,
        calendarWeek
            ? weekStart.add(const Duration(days: 6))
            : DateTime(month.year, month.month + 1, 0),
      );
    }
    if (module == 'education') {
      final raw =
          jsonDecode(
                await rootBundle.loadString('assets/education/lessons.json'),
              )
              as List;
      final lessons = <DbRow>[];
      for (final value in raw.cast<Map>()) {
        final item = value.cast<String, dynamic>();
        lessons.add({
          ...item,
          'read': await repo.setting('lesson.${item['id']}') == 'read',
        });
      }
      return lessons;
    }
    if (module == 'achievements') await repo.refreshAchievements();
    final table = moduleTables[module];
    if (table == null) throw ArgumentError('Unknown module');
    final rows = await repo.records(table);
    final result = <DbRow>[];
    for (final row in rows) {
      if (module == 'budgets') {
        final status = await repo.budgetStatus(row);
        result.add({
          ...row,
          'remaining': status.remaining,
          'spent': status.spent,
          'safe': status.safeDaily,
        });
      } else if (module == 'savings') {
        result.add({...row, 'saved': await repo.goalBalance(row)});
      } else if (module == 'debts') {
        result.add({...row, 'remaining': await repo.debtRemaining(row)});
      } else if (module == 'credits') {
        final denomination = (await repo.db.rows(
          'SELECT w.currency_code,c.decimals FROM wallets w JOIN currencies c ON c.code=w.currency_code WHERE w.id=? AND w.profile_id=?',
          [row['wallet_id'], repo.scope],
        )).single;
        result.add({
          ...row,
          'currency_code': denomination['currency_code'],
          'currency_decimals': denomination['decimals'],
          'remaining': await repo.loanRemaining(row),
        });
      } else if (module == 'subscriptions') {
        final denomination = (await repo.db.rows(
          'SELECT w.currency_code,c.decimals FROM wallets w JOIN currencies c ON c.code=w.currency_code WHERE w.id=? AND w.profile_id=?',
          [row['wallet_id'], repo.scope],
        )).single;
        result.add({
          ...row,
          'currency_code': denomination['currency_code'],
          'currency_decimals': denomination['decimals'],
        });
      } else if (module == 'members') {
        final now = DateTime.now();
        result.add({
          ...row,
          'spent': await repo.memberSpent(
            row['id'] as String,
            DateTime(now.year, now.month),
            DateTime(now.year, now.month + 1, 0),
          ),
          'base_currency': (await repo.baseCurrency()).code,
        });
      } else {
        result.add(row);
      }
    }
    return result;
  }

  Map<String, String> options(List<DbRow> rows, String field) => {
    for (final row in rows) row['id'] as String: row[field] as String,
  };
  Map<String, String> translated(List<String> keys) => {
    for (final key in keys) key: context.tr(key),
  };
  Future<void> add() async {
    final base = await repo.baseCurrency(),
        wallets = await repo.wallets(),
        categories = await repo.categories(),
        members = await repo.records('profile_members'),
        currencies = await repo.db.rows('SELECT * FROM currencies');
    if (!mounted) return;
    final now = DateTime.now(),
        day = isoDay(DateTime.now()),
        walletOptions = options(wallets, 'name');
    final categoryOptions = {
      for (final c in categories.where((c) => c['type'] == 'expense'))
        c['id'] as String: context.categoryText(c['name'] as String),
    };
    final colors = {
      for (final c in [
        0xff315cf5,
        0xff16a34a,
        0xff8b5cf6,
        0xffea580c,
        0xffec4899,
      ])
        '$c':
            '● ${c == 0xff315cf5
                ? 'Blue'
                : c == 0xff16a34a
                ? 'Green'
                : c == 0xff8b5cf6
                ? 'Violet'
                : c == 0xffea580c
                ? 'Orange'
                : 'Pink'}',
    };
    final fields = switch (module) {
      'wallets' => [
        const FieldSpec('name', 'name'),
        FieldSpec(
          'type',
          'wallet',
          options: translated(['cash', 'card', 'virtual', 'savings']),
        ),
        FieldSpec(
          'code',
          'currencies',
          options: {
            for (final c in currencies)
              c['code'] as String: c['code'] as String,
          },
          initial: base.code,
        ),
        const FieldSpec(
          'opening',
          'openingBalance',
          kind: 'money',
          initial: '0',
        ),
        FieldSpec('color', 'color', options: colors),
        FieldSpec(
          'icon',
          'icon',
          options: translated([
            'wallet',
            'card',
            'cash',
            'savings',
            'business',
          ]),
          initial: 'wallet',
        ),
        FieldSpec(
          'member',
          'member',
          options: {'': context.tr('all'), ...options(members, 'name')},
          initial: '',
          required: false,
        ),
        const FieldSpec('included', 'included', kind: 'bool', initial: true),
      ],
      'profiles' => [
        const FieldSpec('name', 'profileName'),
        FieldSpec(
          'type',
          'profiles',
          options: {
            'personal': context.tr('personal'),
            'family': context.tr('family'),
            'business': context.tr('businessProfile'),
          },
        ),
        FieldSpec(
          'code',
          'baseCurrency',
          options: {for (final c in Currency.defaults) c.code: c.code},
        ),
        const FieldSpec('wallet', 'firstWallet'),
        const FieldSpec(
          'opening',
          'openingBalance',
          kind: 'money',
          initial: '0',
        ),
      ],
      'budgets' => [
        const FieldSpec('name', 'name'),
        const FieldSpec('amount', 'limit', kind: 'money'),
        FieldSpec(
          'period',
          'frequency',
          options: translated([
            'daily',
            'weekly',
            'monthly',
            'yearly',
            'custom',
          ]),
          initial: 'monthly',
        ),
        FieldSpec(
          'from',
          'from',
          kind: 'date',
          initial: isoDay(DateTime(now.year, now.month)),
        ),
        FieldSpec(
          'to',
          'to',
          kind: 'date',
          initial: isoDay(DateTime(now.year, now.month + 1, 0)),
        ),
        FieldSpec(
          'category',
          'category',
          options: {'': context.tr('all'), ...categoryOptions},
          required: false,
          initial: '',
        ),
        FieldSpec(
          'wallet',
          'wallet',
          options: {'': context.tr('all'), ...walletOptions},
          required: false,
          initial: '',
        ),
        FieldSpec(
          'member',
          'member',
          options: {'': context.tr('all'), ...options(members, 'name')},
          required: false,
          initial: '',
        ),
        const FieldSpec('thresholds', 'thresholds', initial: '80,90,100'),
        const FieldSpec('rollover', 'rollover', kind: 'bool'),
        const FieldSpec('repeat', 'repeat', kind: 'bool'),
      ],
      'savings' => [
        const FieldSpec('name', 'name'),
        const FieldSpec('target', 'target', kind: 'money'),
        const FieldSpec(
          'opening',
          'openingBalance',
          kind: 'money',
          initial: '0',
        ),
        FieldSpec(
          'due',
          'deadline',
          kind: 'date',
          initial: isoDay(addMonths(civil(now), 6)),
        ),
        const FieldSpec('emergency', 'emergency', kind: 'bool'),
      ],
      'debts' => [
        const FieldSpec('name', 'name'),
        const FieldSpec('person', 'person'),
        const FieldSpec('contact', 'contact', required: false),
        FieldSpec(
          'direction',
          'debts',
          options: translated(['borrow', 'lend']),
        ),
        FieldSpec('wallet', 'wallet', options: walletOptions),
        const FieldSpec('amount', 'amount', kind: 'money'),
        FieldSpec('start', 'from', kind: 'date', initial: day),
        FieldSpec(
          'due',
          'deadline',
          kind: 'date',
          initial: isoDay(addMonths(civil(now), 1)),
        ),
        const FieldSpec('rate', 'annualRate', kind: 'money', initial: '0'),
      ],
      'credits' => [
        const FieldSpec('name', 'name'),
        const FieldSpec('installment', 'installment', kind: 'bool'),
        const FieldSpec('down', 'downPayment', kind: 'money', initial: '0'),
        FieldSpec('wallet', 'wallet', options: walletOptions),
        const FieldSpec('amount', 'principal', kind: 'money'),
        const FieldSpec('rate', 'annualRate', kind: 'money', initial: '0'),
        const FieldSpec('months', 'months', kind: 'number', initial: '12'),
        FieldSpec(
          'method',
          'credits',
          options: translated(['annuity', 'differentiated']),
        ),
        FieldSpec(
          'due',
          'deadline',
          kind: 'date',
          initial: isoDay(addMonths(civil(now), 1)),
        ),
        const FieldSpec('fee', 'fee', kind: 'money', initial: '0'),
      ],
      'subscriptions' => [
        const FieldSpec('name', 'name'),
        const FieldSpec('amount', 'amount', kind: 'money'),
        FieldSpec('wallet', 'wallet', options: walletOptions),
        FieldSpec('category', 'category', options: categoryOptions),
        FieldSpec(
          'frequency',
          'frequency',
          options: translated(['weekly', 'monthly', 'yearly']),
          initial: 'monthly',
        ),
        FieldSpec('date', 'date', kind: 'date', initial: day),
      ],
      'categories' => [
        const FieldSpec('name', 'name'),
        FieldSpec(
          'type',
          'category',
          options: translated(['expense', 'income']),
        ),
        FieldSpec(
          'icon',
          'icon',
          options: {
            'auto': context.tr('recommended'),
            ...translated([
              'food',
              'transport',
              'home',
              'health',
              'shopping',
              'education',
              'entertainment',
              'salary',
              'business',
              'gift',
              'other',
            ]),
          },
          initial: 'auto',
        ),
        FieldSpec('color', 'color', options: colors),
        FieldSpec(
          'parent',
          'parent',
          options: {
            '': context.tr('all'),
            for (final c in categories)
              c['id'] as String: context.categoryText(c['name'] as String),
          },
          initial: '',
          required: false,
        ),
        const FieldSpec('essential', 'essential', kind: 'bool'),
      ],
      'members' => [
        const FieldSpec('name', 'name'),
        FieldSpec(
          'role',
          'profiles',
          options: {
            'member': context.tr('member'),
            'child': context.tr('child'),
          },
        ),
        const FieldSpec('limit', 'limit', kind: 'money', required: false),
      ],
      'currencies' => [
        FieldSpec(
          'from',
          'from',
          options: {
            for (final c in currencies)
              c['code'] as String: c['code'] as String,
          },
          initial: 'USD',
        ),
        FieldSpec(
          'to',
          'to',
          options: {
            for (final c in currencies)
              c['code'] as String: c['code'] as String,
          },
          initial: base.code,
        ),
        const FieldSpec('rate', 'rate', kind: 'money'),
        FieldSpec('date', 'date', kind: 'date', initial: day),
      ],
      'reminders' => [
        const FieldSpec('title', 'name'),
        const FieldSpec('body', 'note', kind: 'note'),
        FieldSpec('date', 'date', kind: 'date', initial: day),
      ],
      'recurring' => [
        const FieldSpec('name', 'name'),
        FieldSpec('wallet', 'wallet', options: walletOptions),
        FieldSpec('category', 'category', options: categoryOptions),
        const FieldSpec('amount', 'amount', kind: 'money'),
        FieldSpec(
          'kind',
          'transactions',
          options: translated(['expense', 'income']),
        ),
        FieldSpec(
          'frequency',
          'frequency',
          options: translated(['daily', 'weekly', 'monthly', 'yearly']),
          initial: 'monthly',
        ),
        const FieldSpec('interval', 'interval', kind: 'number', initial: '1'),
        FieldSpec('start', 'from', kind: 'date', initial: day),
        const FieldSpec('end', 'to', kind: 'date', required: false),
        const FieldSpec('auto', 'autoPost', kind: 'bool'),
      ],
      'achievements' => [
        const FieldSpec('name', 'challenge'),
        FieldSpec(
          'days',
          'deadline',
          options: {
            '7': '7 ${context.tr('daily')}',
            '30': '30 ${context.tr('daily')}',
          },
        ),
        const FieldSpec(
          'goal',
          'target',
          kind: 'money',
          hint: 'challengeExplain',
        ),
      ],
      _ => <FieldSpec>[],
    };
    if (!mounted) return;
    if (fields.isEmpty) {
      if (module == 'calendar') {
        context.push('/add', extra: {'date': isoDay(selectedDay ?? now)});
      }
      return;
    }
    final result = await recordForm(context, module, fields);
    if (result == null || !mounted) return;
    await runAction(context, () async {
      int money(String key, {Currency? c}) =>
          Money.parse(result[key] as String, c ?? base).minor;
      DateTime date(String key) => DateTime.parse(result[key] as String);
      String? optional(String key) =>
          (result[key] as String? ?? '').isEmpty ? null : result[key] as String;
      final wallet = wallets
          .where((w) => w['id'] == result['wallet'])
          .firstOrNull;
      final native = wallet == null
          ? base
          : await repo.currency(wallet['currency_code'] as String);
      switch (module) {
        case 'wallets':
          await repo.createWallet(
            name: result['name'] as String,
            code: result['code'] as String,
            type: result['type'] as String,
            openingMinor: money(
              'opening',
              c: await repo.currency(result['code'] as String),
            ),
            color: int.parse(result['color'] as String),
            included: result['included'] as bool,
            memberId: optional('member'),
            icon: result['icon'] as String,
          );
        case 'profiles':
          await repo.createProfile(
            name: result['name'] as String,
            type: result['type'] as String,
            baseCode: result['code'] as String,
            walletName: result['wallet'] as String,
            openingMinor: money(
              'opening',
              c: await repo.currency(result['code'] as String),
            ),
          );
        case 'budgets':
          final thresholds =
              (result['thresholds'] as String)
                  .split(',')
                  .map((t) => int.parse(t.trim()))
                  .toSet()
                  .toList()
                ..sort();
          if (thresholds.isEmpty || thresholds.any((t) => t < 1 || t > 100)) {
            throw ArgumentError('Thresholds must be between 1 and 100');
          }
          await repo.addRecord('budgets', {
            'name': result['name'],
            'limit_minor': money('amount'),
            'start_date': isoDay(date('from')),
            'end_date': isoDay(date('to')),
            'period': result['period'],
            'category_id': optional('category'),
            'wallet_id': optional('wallet'),
            'member_id': optional('member'),
            'thresholds': thresholds.join(','),
            'rollover': result['rollover'] == true ? 1 : 0,
            'repeating': result['repeat'] == true ? 1 : 0,
          });
        case 'savings':
          await repo.createGoal(
            result['name'] as String,
            money('target'),
            date('due'),
            emergency: result['emergency'] as bool,
            openingMinor: money('opening'),
          );
        case 'debts':
          await repo.createDebt(
            name: result['name'] as String,
            person: result['person'] as String,
            contact: result['contact'] as String,
            direction: result['direction'] as String,
            walletId: result['wallet'] as String,
            principal: money('amount', c: native),
            start: date('start'),
            due: date('due'),
            annualRate: result['rate'] as String,
          );
        case 'credits':
          await repo.createLoan(
            name: result['name'] as String,
            walletId: result['wallet'] as String,
            principal: money('amount', c: native),
            annualRate: result['rate'] as String,
            months: int.parse(result['months'] as String),
            firstDue: date('due'),
            method: LoanMethod.values.byName(result['method'] as String),
            monthlyFee: money('fee', c: native),
            installment: result['installment'] as bool,
            downPayment: money('down', c: native),
          );
        case 'subscriptions':
          final id = await repo.addRecord('subscriptions', {
            'name': result['name'],
            'amount_minor': money('amount', c: native),
            'wallet_id': result['wallet'],
            'category_id': result['category'],
            'frequency': result['frequency'],
            'next_date': isoDay(date('date')),
            'anchor_day': date('date').day,
          });
          await repo.addRecord('subscription_prices', {
            'subscription_id': id,
            'amount_minor': money('amount', c: native),
            'changed_at': DateTime.now().millisecondsSinceEpoch,
          });
        case 'categories':
          final parent = optional('parent');
          if (parent != null &&
              categories.singleWhere((c) => c['id'] == parent)['type'] !=
                  result['type']) {
            throw ArgumentError('Parent category must have the same type');
          }
          await repo.addRecord('categories', {
            'name': result['name'],
            'type': result['type'],
            'icon': result['icon'] == 'auto'
                ? await repo.suggestedCategoryIcon(result['name'] as String)
                : result['icon'],
            'color': int.parse(result['color'] as String),
            'parent_id': parent,
            'essential': result['essential'] == true ? 1 : 0,
          });
        case 'members':
          await repo.addRecord('profile_members', {
            'name': result['name'],
            'role': result['role'],
            'limit_minor': optional('limit') == null ? null : money('limit'),
          });
        case 'currencies':
          await repo.addRate(
            result['from'] as String,
            result['to'] as String,
            result['rate'] as String,
            date('date'),
          );
        case 'reminders':
          final permission = await ref
              .read(notificationProvider)
              .requestPermission();
          if (!permission) {
            throw StateError('Notification permission was not granted');
          }
          final due = date('date').add(const Duration(hours: 9));
          await repo.addRecord('reminders', {
            'title': result['title'],
            'body': result['body'],
            'due_at': due.millisecondsSinceEpoch,
            'notification_id':
                DateTime.now().microsecondsSinceEpoch % 2147483000,
          });
          await ref.read(notificationProvider).reconcile(repo);
        case 'recurring':
          final start = date('start'),
              end = optional('end') == null ? null : date('end'),
              interval = int.parse(result['interval'] as String);
          RecurringRule(
            id: 'validate',
            start: start,
            end: end,
            frequency: Frequency.values.byName(result['frequency'] as String),
            interval: interval,
          );
          final kind = result['kind'] as String,
              category = kind == 'income'
                  ? await repo.categoryId('salary', type: 'income')
                  : result['category'] as String;
          final input = TransactionInput(
            kind: kind,
            title: result['name'] as String,
            walletId: result['wallet'] as String,
            categoryId: category,
            amountMinor: money('amount', c: native),
            date: start,
          );
          await repo.addRecord('recurring_rules', {
            'name': result['name'],
            'frequency': result['frequency'],
            'interval': interval,
            'start_date': isoDay(start),
            'end_date': end == null ? null : isoDay(end),
            'auto_post': result['auto'] == true ? 1 : 0,
            'data_json': jsonEncode(input.toJson()),
          });
          await repo.catchUp();
        case 'achievements':
          await repo.addRecord('challenges', {
            'name': result['name'],
            'start_date': day,
            'end_date': isoDay(
              now.add(Duration(days: int.parse(result['days'] as String) - 1)),
            ),
            'goal_minor': money('goal'),
          });
      }
    });
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(changesProvider);
    return PageLayout(
      title: module,
      actions: [
        if (module == 'credits')
          IconButton(
            tooltip: context.tr('calculator'),
            icon: const MIcon('currency'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (c) => const CreditCalculatorPage(),
              ),
            ),
          ),
        if (module == 'currencies')
          IconButton(
            tooltip: context.tr('currencies'),
            onPressed: () => runAction(context, addCurrency),
            icon: const MIcon('category'),
          ),
        if (!['education', 'templates'].contains(module))
          IconButton(
            tooltip: context.tr('add'),
            onPressed: add,
            icon: const MIcon('add'),
          ),
        if (module == 'currencies')
          IconButton(
            tooltip: context.tr('convert'),
            onPressed: converter,
            icon: const MIcon('currency'),
          ),
        if (module == 'wallets')
          IconButton(
            tooltip: context.tr('reconcile'),
            onPressed: () => runAction(context, repo.db.integrity),
            icon: const MIcon('shield'),
          ),
      ],
      child: DataView(
        future: load(),
        retry: () => setState(() {}),
        builder: (rows) {
          if (module == 'calendar') return calendar(rows);
          if (module == 'education') {
            return Column(
              children: [
                for (final lesson in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Panel(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const MIcon(
                          'education',
                          color: MizonColors.primary,
                        ),
                        title: Text(_lessonText(lesson, 'title')),
                        trailing: MIcon(
                          lesson['read'] == true ? 'check' : 'chevron',
                          size: 18,
                        ),
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: Text(_lessonText(lesson, 'title')),
                            content: SingleChildScrollView(
                              child: Text(
                                _lessonText(lesson, 'body'),
                                style: const TextStyle(height: 1.7),
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () async {
                                  await repo.setSetting(
                                    'lesson.${lesson['id']}',
                                    'read',
                                  );
                                  if (context.mounted && c.mounted) {
                                    Navigator.pop(c);
                                  }
                                },
                                child: Text(context.tr('confirm')),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }
          if (module == 'achievements') return achievements(rows);
          if (rows.isEmpty) {
            return EmptyState(
              icon: switch (module) {
                'savings' => 'goal',
                'budgets' => 'budget',
                _ => 'wallet',
              },
              onAdd: module == 'templates' ? () => context.push('/add') : add,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (module == 'wallets')
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    context.tr('noBank'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (module == 'subscriptions') subscriptionSummary(),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: card(row),
                ),
              if (module == 'recurring') ...[
                const SectionTitle('pending'),
                DataView(
                  future: repo.records(
                    'recurring_occurrences',
                    orderBy: 'due_date',
                  ),
                  builder: (occurrences) => Column(
                    children: [
                      for (final occurrence in occurrences.where(
                        (o) => ['pending', 'failed'].contains(o['status']),
                      ))
                        Panel(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(occurrence['due_date'] as String),
                            subtitle: Text(
                              context.tr(occurrence['status'] as String),
                            ),
                            trailing: FilledButton(
                              onPressed: () => runAction(
                                context,
                                () => repo.postOccurrence(
                                  occurrence['id'] as String,
                                ),
                              ),
                              child: Text(context.tr('confirm')),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget subscriptionSummary() => DataView(
    future: repo.subscriptionTotals(),
    builder: (totals) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('activeSubscriptionsTotal'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            for (final row in totals)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${context.tr(row['frequency'] as String)}: ${Money(number(row, 'amount'), Currency(row['currency_code'] as String, row['decimals'] as int)).format()}',
                ),
              ),
          ],
        ),
      ),
    ),
  );

  String _lessonText(DbRow lesson, String key) {
    final locale = ref.read(localeProvider), values = lesson[key] as Map;
    final text = values[locale == 'uz_Cyrl' ? 'uz' : locale] as String;
    return locale == 'uz_Cyrl' ? uzCyrillic(text) : text;
  }

  Widget card(DbRow row) {
    final name =
        (row['name'] ??
                row['title'] ??
                (module == 'currencies'
                    ? '${row['from_code']} → ${row['to_code']}'
                    : row['achievement_key']) ??
                'MIZON')
            as String;
    final archived = row['archived'] == 1;
    final icon = switch (module) {
      'wallets' => row['icon'] as String? ?? 'wallet',
      'budgets' => 'budget',
      'savings' => 'goal',
      'debts' => 'debt',
      'credits' => 'credit',
      'subscriptions' => 'subscription',
      'profiles' || 'members' => 'profile',
      'categories' => row['icon'] as String,
      'currencies' => 'currency',
      'recurring' => 'repeat',
      'reminders' => 'bell',
      _ => 'star',
    };
    return Panel(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => detail(row),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: MIcon(
                      icon,
                      color: archived
                          ? Colors.grey
                          : Color(
                              number(row, 'color') == 0
                                  ? 0xff315cf5
                                  : number(row, 'color'),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    module == 'categories' ? context.categoryText(name) : name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (module == 'profiles' && row['id'] == repo.profileId)
                  const MIcon('check', color: MizonColors.income)
                else
                  const MIcon('chevron', size: 18),
              ],
            ),
            const SizedBox(height: 16),
            if (module == 'wallets') ...[
              AmountText(
                number(row, 'balance'),
                Currency(
                  row['currency_code'] as String,
                  row['currency_decimals'] as int? ?? 2,
                ),
                size: 24,
              ),
              const SizedBox(height: 8),
              Text(
                '${context.tr(row['type'] as String)}${archived ? ' · ${context.tr('archive')}' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (module == 'budgets') ...[
              FutureBuilder(
                future: repo.baseCurrency(),
                builder: (c, s) => s.hasData
                    ? AmountText(number(row, 'remaining'), s.data!, size: 24)
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (number(row, 'spent') / number(row, 'limit_minor'))
                      .clamp(0, 1),
                  minHeight: 8,
                  color: number(row, 'remaining') < 0
                      ? MizonColors.expense
                      : MizonColors.primary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${row['start_date']} — ${row['end_date']}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (module == 'savings') ...[
              Text(
                '${number(row, 'saved') * 100 ~/ number(row, 'target_minor')}%',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (number(row, 'saved') / number(row, 'target_minor'))
                      .clamp(0, 1),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 12),
              Text('${context.tr('deadline')}: ${row['due_date']}'),
            ],
            if (module == 'debts' || module == 'credits') ...[
              AmountText(
                number(row, 'remaining'),
                Currency(row['currency_code'] as String? ?? 'UZS', 2),
                size: 24,
              ),
              const SizedBox(height: 8),
              Text(
                module == 'debts'
                    ? '${row['person']} · ${context.tr(row['direction'] as String)} · ${row['due_date']}'
                    : '${row['months']} ${context.tr('month')} · ${context.tr(row['method'] as String)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (module == 'subscriptions') ...[
              AmountText(
                number(row, 'amount_minor'),
                Currency(
                  row['currency_code'] as String,
                  row['currency_decimals'] as int? ?? 2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${context.tr(row['frequency'] as String)} · ${row['next_date']}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(context.tr(row['active'] == 1 ? 'active' : 'paused')),
            ],
            if (module == 'recurring')
              Text(
                '${context.tr(row['frequency'] as String)} · ${context.tr(row['paused'] == 1
                    ? 'paused'
                    : row['auto_post'] == 1
                    ? 'autoPost'
                    : 'pending')}',
              ),
            if (module == 'currencies')
              Text(
                '${row['ratio']} · ${row['rate_date']}',
                style: const TextStyle(fontFeatures: moneyFeatures),
              ),
            if (module == 'members') ...[
              Text(context.tr('localOnly')),
              const SizedBox(height: 8),
              Text(
                '${context.tr('spent')}: ${Money(number(row, 'spent'), Currency(row['base_currency'] as String, 2)).format()}',
              ),
              if (row['limit_minor'] != null)
                Text(
                  '${context.tr('limit')}: ${Money(number(row, 'limit_minor'), Currency(row['base_currency'] as String, 2)).format()}',
                ),
            ],
            if (module == 'profiles')
              Text(
                context.tr(
                  row['type'] == 'business'
                      ? 'businessProfile'
                      : row['type'] as String,
                ),
              ),
            if (module == 'reminders')
              Text(
                '${DateTime.fromMillisecondsSinceEpoch(number(row, 'due_at'))} · ${context.tr(row['enabled'] == 1 ? 'active' : 'paused')}',
              ),
          ],
        ),
      ),
    );
  }

  Future<void> detail(DbRow row) async {
    final base = await repo.baseCurrency();
    if (!mounted) return;
    switch (module) {
      case 'profiles':
        if (row['id'] == repo.scope) {
          await rename(row, 'profiles', profile: true);
          return;
        }
        if (await repo.security.hasPin(row['id'] as String)) {
          if (!mounted) return;
          final fields = await recordForm(context, 'unlock', [
            const FieldSpec('pin', 'pin', kind: 'password'),
          ]);
          if (fields == null) return;
          if (!await repo.security.verifyPin(
            row['id'] as String,
            fields['pin'] as String,
          )) {
            throw StateError('Invalid PIN');
          }
        }
        await repo.switchProfile(row['id'] as String);
        if (mounted) context.go('/');
      case 'wallets':
        await actions(row, {
          'transactions': () async {
            context.push('/transactions?wallet=${row['id']}');
          },
          'edit': () => editWallet(row),
          'archive': () => repo.updateRecord('wallets', row['id'] as String, {
            'archived': row['archived'] == 1 ? 0 : 1,
          }),
          'arrowUp': () => repo.updateRecord('wallets', row['id'] as String, {
            'sort_order': -DateTime.now().millisecondsSinceEpoch,
          }),
        });
      case 'budgets':
        await actions(row, {
          'edit': () => editBudget(row, base),
          'history': () async {
            final periods = await repo.db.rows(
              'SELECT * FROM budget_periods WHERE budget_id=? AND profile_id=? ORDER BY start_date DESC',
              [row['id'], repo.scope],
            );
            if (!mounted) return;
            await showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(context.tr('history')),
                content: SingleChildScrollView(
                  child: Text(
                    periods.isEmpty
                        ? context.tr('empty')
                        : periods
                              .map(
                                (p) =>
                                    '${p['start_date']} — ${p['end_date']}\n${context.tr('limit')}: ${Money(number(p, 'limit_minor'), base).format()} · ${context.tr('spent')}: ${Money(number(p, 'spent_minor'), base).format()}\n${context.tr('rollover')}: ${Money(number(p, 'carry_minor'), base).format()}',
                              )
                              .join('\n\n'),
                  ),
                ),
              ),
            );
          },
          'archive': () => repo.updateRecord('budgets', row['id'] as String, {
            'archived': row['archived'] == 1 ? 0 : 1,
          }),
        });
      case 'savings':
        await actions(row, {
          'deposit': () => contribute(row, false),
          'withdraw': () => contribute(row, true),
          'edit': () => editGoal(row, base),
          'history': () => goalHistory(row, base),
        });
      case 'debts':
        await actions(row, {
          'pay': () => payDebt(row),
          'history': () => debtHistory(row, base),
        });
      case 'credits':
        await loanDetail(row, base);
      case 'subscriptions':
        await actions(row, {
          'pay': () => repo.paySubscription(row),
          'edit': () => editSubscription(row, base),
          'paused': () => repo.updateRecord(
            'subscriptions',
            row['id'] as String,
            {'active': row['active'] == 1 ? 0 : 1},
          ),
          'history': () async {
            final prices = await repo.db.rows(
              'SELECT * FROM subscription_prices WHERE subscription_id=? AND profile_id=? ORDER BY changed_at DESC',
              [row['id'], repo.scope],
            );
            if (mounted) {
              await showDialog<void>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(context.tr('history')),
                  content: Text(
                    prices
                        .map(
                          (p) =>
                              Money(number(p, 'amount_minor'), base).format(),
                        )
                        .join('\n'),
                  ),
                ),
              );
            }
          },
        });
      case 'categories':
        await actions(row, {
          'edit': () => editCategory(row),
          'arrowUp': () => repo.updateRecord(
            'categories',
            row['id'] as String,
            {'sort_order': -DateTime.now().millisecondsSinceEpoch},
          ),
          'rule': () => categoryRule(row),
          'merge': () => merge(row),
          'archive': () => repo.updateRecord(
            'categories',
            row['id'] as String,
            {'archived': row['archived'] == 1 ? 0 : 1},
          ),
          'transactions': () async {
            context.push('/transactions?category=${row['id']}');
          },
        });
      case 'members':
        await editMember(row, base);
      case 'recurring':
        await actions(row, {
          'paused': () => repo.updateRecord(
            'recurring_rules',
            row['id'] as String,
            {'paused': row['paused'] == 1 ? 0 : 1},
          ),
          'autoPost': () => repo.updateRecord(
            'recurring_rules',
            row['id'] as String,
            {'auto_post': row['auto_post'] == 1 ? 0 : 1},
          ),
        });
      case 'reminders':
        await repo.updateRecord('reminders', row['id'] as String, {
          'enabled': row['enabled'] == 1 ? 0 : 1,
        });
        await ref.read(notificationProvider).reconcile(repo);
      case 'templates':
        if (mounted) {
          context.push(
            '/add',
            extra: jsonDecode(row['data_json'] as String) as DbRow,
          );
        }
      case 'currencies':
        await converter();
    }
  }

  Future<void> actions(
    DbRow row,
    Map<String, Future<void> Function()> actions,
  ) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (c) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final key in actions.keys)
              ListTile(
                minTileHeight: 58,
                title: Text(context.tr(key)),
                trailing: const MIcon('chevron', size: 18),
                onTap: () => Navigator.pop(c, key),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) {
      await runAction(context, actions[chosen]!, success: false);
    }
  }

  Future<void> rename(DbRow row, String table, {bool profile = false}) async {
    final fields = await recordForm(context, 'edit', [
      FieldSpec('name', 'name', initial: row['name']),
    ]);
    if (fields == null) return;
    if (profile) {
      await repo.db.run('UPDATE profiles SET name=? WHERE id=?', [
        fields['name'],
        row['id'],
      ]);
      repo.changed();
    } else {
      await repo.updateRecord(table, row['id'] as String, {
        'name': fields['name'],
      });
    }
  }

  Future<void> editWallet(DbRow row) async {
    final members = await repo.records('profile_members');
    if (!mounted) return;
    final result = await recordForm(context, 'edit', [
      FieldSpec('name', 'name', initial: row['name']),
      FieldSpec(
        'icon',
        'icon',
        options: translated(['wallet', 'card', 'cash', 'savings', 'business']),
        initial: row['icon'],
      ),
      FieldSpec(
        'member',
        'member',
        options: {'': context.tr('all'), ...options(members, 'name')},
        initial: row['member_id'] ?? '',
        required: false,
      ),
      FieldSpec('included', 'included', kind: 'bool', initial: row['included']),
      FieldSpec(
        'color',
        'color',
        options: {
          for (final color in [
            0xff315cf5,
            0xff16a34a,
            0xff8b5cf6,
            0xffea580c,
            0xffec4899,
          ])
            '$color': '#${color.toRadixString(16).substring(2)}',
        },
        initial: '${row['color']}',
      ),
    ]);
    if (result != null) {
      await repo.updateRecord('wallets', row['id'] as String, {
        'name': result['name'],
        'included': result['included'] == true ? 1 : 0,
        'icon': result['icon'],
        'member_id': result['member'] == '' ? null : result['member'],
        'color': int.parse(result['color'] as String),
      });
    }
  }

  Future<void> editCategory(DbRow row) async {
    final categories = await repo.categories();
    if (!mounted) return;
    final fields = await recordForm(context, 'edit', [
      FieldSpec(
        'name',
        'name',
        initial: context.categoryText(row['name'] as String),
      ),
      FieldSpec(
        'icon',
        'icon',
        options: translated([
          'food',
          'transport',
          'home',
          'health',
          'shopping',
          'education',
          'entertainment',
          'salary',
          'business',
          'gift',
          'other',
        ]),
        initial: row['icon'],
      ),
      FieldSpec(
        'color',
        'color',
        options: {
          for (final color in {
            row['color'] as int,
            0xff315cf5,
            0xff16a34a,
            0xff8b5cf6,
            0xffea580c,
            0xffec4899,
          })
            '$color': '#${color.toRadixString(16).substring(2)}',
        },
        initial: '${row['color']}',
      ),
      FieldSpec(
        'parent',
        'parent',
        options: {
          '': context.tr('all'),
          for (final c in categories.where(
            (c) => c['id'] != row['id'] && c['type'] == row['type'],
          ))
            c['id'] as String: context.categoryText(c['name'] as String),
        },
        initial: row['parent_id'] ?? '',
        required: false,
      ),
      FieldSpec(
        'essential',
        'essential',
        kind: 'bool',
        initial: row['essential'],
      ),
    ]);
    if (fields != null) {
      await repo.updateRecord('categories', row['id'] as String, {
        'name': fields['name'],
        'icon': fields['icon'],
        'color': int.parse(fields['color'] as String),
        'parent_id': fields['parent'] == '' ? null : fields['parent'],
        'essential': fields['essential'] == true ? 1 : 0,
      });
    }
  }

  Future<void> editMember(DbRow row, Currency base) async {
    final fields = await recordForm(context, 'edit', [
      FieldSpec('name', 'name', initial: row['name']),
      FieldSpec(
        'role',
        'profiles',
        options: {
          'owner': context.tr('owner'),
          'member': context.tr('member'),
          'child': context.tr('child'),
        },
        initial: row['role'],
      ),
      FieldSpec(
        'limit',
        'limit',
        kind: 'money',
        required: false,
        initial: row['limit_minor'] == null
            ? ''
            : Money(number(row, 'limit_minor'), base).decimal,
      ),
    ]);
    if (fields != null) {
      await repo.updateRecord('profile_members', row['id'] as String, {
        'name': fields['name'],
        'role': fields['role'],
        'limit_minor': fields['limit'] == ''
            ? null
            : Money.parse(fields['limit'] as String, base).minor,
      });
    }
  }

  Future<void> editBudget(DbRow row, Currency base) async {
    final fields = await recordForm(context, 'edit', [
      FieldSpec('name', 'name', initial: row['name']),
      FieldSpec(
        'limit',
        'limit',
        kind: 'money',
        initial: Money(number(row, 'limit_minor'), base).decimal,
      ),
      FieldSpec('thresholds', 'thresholds', initial: row['thresholds']),
      FieldSpec('to', 'deadline', kind: 'date', initial: row['end_date']),
    ]);
    if (fields == null) return;
    final thresholds = (fields['thresholds'] as String)
        .split(',')
        .map(int.parse)
        .toList();
    if (thresholds.any((t) => t < 1 || t > 100)) {
      throw ArgumentError('Invalid thresholds');
    }
    await repo.updateRecord('budgets', row['id'] as String, {
      'name': fields['name'],
      'limit_minor': Money.parse(fields['limit'] as String, base).minor,
      'thresholds': thresholds.join(','),
      'end_date': fields['to'],
    });
  }

  Future<void> editGoal(DbRow row, Currency base) async {
    final fields = await recordForm(context, 'edit', [
      FieldSpec('name', 'name', initial: row['name']),
      FieldSpec(
        'target',
        'target',
        kind: 'money',
        initial: Money(number(row, 'target_minor'), base).decimal,
      ),
      FieldSpec('date', 'deadline', kind: 'date', initial: row['due_date']),
    ]);
    if (fields != null) {
      await repo.updateRecord('savings_goals', row['id'] as String, {
        'name': fields['name'],
        'target_minor': Money.parse(fields['target'] as String, base).minor,
        'due_date': fields['date'],
      });
    }
  }

  Future<void> contribute(DbRow goal, bool withdraw) async {
    final base = await repo.baseCurrency(),
        wallets = (await repo.wallets())
            .where(
              (w) =>
                  w['id'] != goal['wallet_id'] &&
                  w['currency_code'] == base.code,
            )
            .toList();
    if (!mounted) return;
    final fields =
        await recordForm(context, withdraw ? 'withdraw' : 'deposit', [
          FieldSpec('wallet', 'wallet', options: options(wallets, 'name')),
          const FieldSpec('amount', 'amount', kind: 'money'),
        ]);
    if (fields != null) {
      await repo.contribute(
        goal,
        fields['wallet'] as String,
        Money.parse(fields['amount'] as String, base).minor,
        withdraw: withdraw,
      );
    }
  }

  Future<void> goalHistory(DbRow goal, Currency base) async {
    final saved = await repo.goalBalance(goal),
        plan = const SavingsEngine().plan(
          number(goal, 'target_minor'),
          saved,
          DateTime.parse(goal['due_date'] as String),
          DateTime.now(),
        );
    final contributions = await repo.db.rows(
      "SELECT c.*,t.local_date FROM savings_contributions c JOIN transactions t ON t.id=c.transaction_id WHERE c.goal_id=? AND c.profile_id=? AND t.status='posted' ORDER BY t.happened_at DESC",
      [goal['id'], repo.scope],
    );
    final oldest = contributions.isEmpty
        ? null
        : DateTime.parse(contributions.last['local_date'] as String);
    final estimate = const SavingsEngine().estimateCompletion(
      plan.remaining,
      contributions.fold(0, (sum, c) => sum + number(c, 'minor')),
      oldest == null
          ? 0
          : civil(DateTime.now()).difference(civil(oldest)).inDays + 1,
      DateTime.now(),
    );
    if (mounted) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(context.tr('savings')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.tr('goalEstimate')}: ${estimate == null ? context.tr('noHistory') : isoDay(estimate)}',
                ),
                const SizedBox(height: 12),
                for (final item in [
                  ('daily', plan.daily),
                  ('weekly', plan.weekly),
                  ('monthly', plan.monthly),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      '${context.tr(item.$1)}: ${Money(item.$2, base).format()}',
                    ),
                  ),
                for (final item in contributions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      '${item['local_date']} · ${Money(number(item, 'minor'), base).format()}',
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }
  }

  Future<void> payDebt(DbRow debt) async {
    final native = await repo.currency(debt['currency_code'] as String),
        remaining = await repo.debtRemaining(debt);
    if (!mounted) return;
    final fields = await recordForm(context, 'pay', [
      FieldSpec(
        'principal',
        'principal',
        kind: 'money',
        initial: Money(remaining, native).decimal,
      ),
      const FieldSpec('interest', 'interest', kind: 'money', initial: '0'),
    ]);
    if (fields != null) {
      await repo.payDebt(
        debt,
        Money.parse(fields['principal'] as String, native).minor,
        Money.parse(fields['interest'] as String, native).minor,
        DateTime.now(),
      );
    }
  }

  Future<void> debtHistory(DbRow debt, Currency base) async {
    final payments = await repo.db.rows(
      "SELECT p.*,t.status FROM debt_payments p JOIN transactions t ON t.id=p.transaction_id WHERE p.debt_id=? AND p.profile_id=? ORDER BY paid_date DESC",
      [debt['id'], repo.scope],
    );
    final native = await repo.currency(debt['currency_code'] as String);
    if (mounted) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(context.tr('history')),
          content: SingleChildScrollView(
            child: Text(
              payments.isEmpty
                  ? context.tr('empty')
                  : payments
                        .map(
                          (p) =>
                              '${p['paid_date']} · ${Money(const DebtEngine().paymentTotal(number(p, 'principal_minor'), number(p, 'interest_minor')), native).format()} · ${p['status']}',
                        )
                        .join('\n\n'),
            ),
          ),
        ),
      );
    }
  }

  Future<void> loanDetail(DbRow loan, Currency base) async {
    final schedule = await repo.loanSchedule(loan['id'] as String),
        wallets = await repo.wallets(archived: true),
        native = await repo.currency(
          wallets.singleWhere(
                (w) => w['id'] == loan['wallet_id'],
              )['currency_code']
              as String,
        );
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .8,
        minChildSize: .4,
        builder: (c, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              loan['name'] as String,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('principal')),
                  const SizedBox(height: 8),
                  AmountText(number(loan, 'principal_minor'), native),
                  if (loan['origination'] == 'installment') ...[
                    const SizedBox(height: 12),
                    Text(context.tr('downPayment')),
                    const SizedBox(height: 8),
                    AmountText(number(loan, 'down_payment_minor'), native),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () async {
                final fields = await recordForm(context, 'prepay', [
                  const FieldSpec('amount', 'principal', kind: 'money'),
                ]);
                if (fields != null && mounted) {
                  await runAction(
                    context,
                    () => repo.prepayLoan(
                      loan,
                      Money.parse(fields['amount'] as String, native).minor,
                    ),
                  );
                  if (context.mounted && c.mounted) Navigator.pop(c);
                }
              },
              child: Text(context.tr('prepay')),
            ),
            const SectionTitle('schedule'),
            for (final part in schedule)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${part['number']} · ${part['due_date']}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      for (final item in [
                        ('principal', 'principal_minor'),
                        ('interest', 'interest_minor'),
                        ('fee', 'fee_minor'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '${context.tr(item.$1)}: ${Money(number(part, item.$2), native).format()}',
                          ),
                        ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: part['transaction_status'] == 'posted'
                            ? null
                            : () async {
                                if (!await askConfirm(context, 'pay') ||
                                    !mounted) {
                                  return;
                                }
                                await runAction(
                                  context,
                                  () => repo.payInstallment(loan, part),
                                );
                                if (context.mounted && c.mounted) {
                                  Navigator.pop(c);
                                }
                              },
                        child: Text(
                          context.tr(
                            part['transaction_status'] == 'posted'
                                ? 'paid'
                                : 'pay',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> editSubscription(DbRow row, Currency base) async {
    final wallets = await repo.wallets(archived: true),
        native = await repo.currency(
          wallets.singleWhere(
                (w) => w['id'] == row['wallet_id'],
              )['currency_code']
              as String,
        );
    if (!mounted) return;
    final fields = await recordForm(context, 'edit', [
      FieldSpec('name', 'name', initial: row['name']),
      FieldSpec(
        'amount',
        'amount',
        kind: 'money',
        initial: Money(number(row, 'amount_minor'), native).decimal,
      ),
      FieldSpec('date', 'date', kind: 'date', initial: row['next_date']),
    ]);
    if (fields == null) return;
    await repo.db.transaction(() async {
      final amount = Money.parse(fields['amount'] as String, native).minor;
      if (amount != row['amount_minor']) {
        await repo.addRecord('subscription_prices', {
          'subscription_id': row['id'],
          'amount_minor': amount,
          'changed_at': DateTime.now().millisecondsSinceEpoch,
        });
      }
      await repo.updateRecord('subscriptions', row['id'] as String, {
        'name': fields['name'],
        'amount_minor': amount,
        'next_date': fields['date'],
      });
    });
  }

  Future<void> categoryRule(DbRow category) async {
    final fields = await recordForm(context, 'rule', [
      const FieldSpec('keyword', 'keyword'),
    ]);
    if (fields == null) return;
    await repo.db.run(
      'INSERT INTO category_rules(id,profile_id,keyword,category_id,priority) VALUES(?,?,?,?,0) ON CONFLICT(profile_id,keyword,priority) DO UPDATE SET category_id=excluded.category_id',
      [
        newId(),
        repo.scope,
        normalizeText(fields['keyword'] as String),
        category['id'],
      ],
    );
    repo.changed();
  }

  Future<void> merge(DbRow category) async {
    final categories = (await repo.categories())
        .where(
          (c) => c['id'] != category['id'] && c['type'] == category['type'],
        )
        .toList();
    if (!mounted) return;
    final fields = await recordForm(context, 'merge', [
      FieldSpec(
        'target',
        'category',
        options: {
          for (final c in categories)
            c['id'] as String: context.categoryText(c['name'] as String),
        },
      ),
    ]);
    if (fields != null) {
      await repo.mergeCategories(
        category['id'] as String,
        fields['target'] as String,
      );
    }
  }

  Future<void> converter() async {
    final currencies = await repo.db.rows('SELECT * FROM currencies');
    if (!mounted) return;
    final codes = {
      for (final c in currencies) c['code'] as String: c['code'] as String,
    };
    final fields = await recordForm(context, 'convert', [
      FieldSpec('from', 'from', options: codes, initial: 'USD'),
      FieldSpec('to', 'to', options: codes, initial: 'UZS'),
      const FieldSpec('amount', 'amount', kind: 'money'),
    ]);
    if (fields == null) return;
    final from = await repo.currency(fields['from'] as String),
        to = await repo.currency(fields['to'] as String),
        rate = await repo.exchange(
          fields['from'] as String,
          fields['to'] as String,
          DateTime.now(),
        );
    final converted = Money.parse(
      fields['amount'] as String,
      from,
    ).convert(to, rate);
    if (mounted) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(context.tr('convert')),
          content: Text(converted.format()),
        ),
      );
    }
  }

  Widget calendar(List<DbRow> events) {
    final start = civil(month),
        days = daysInMonth(month.year, month.month),
        offset =
            (start.weekday -
                (ref.watch(formatPreferencesProvider)['week_start'] == 'sunday'
                    ? 7
                    : 1) +
                7) %
            7;
    final visible = selectedDay == null
        ? events
        : events.where((e) => e['date'] == isoDay(selectedDay!)).toList();
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: context.tr('from'),
              onPressed: () => setState(() {
                month = DateTime(month.year, month.month - 1);
                selectedDay = null;
              }),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${month.year} / ${month.month.toString().padLeft(2, '0')}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: context.tr('to'),
              onPressed: () => setState(() {
                month = DateTime(month.year, month.month + 1);
                selectedDay = null;
              }),
              icon: const MIcon('chevron'),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(context.tr('month')),
              selected: !calendarWeek,
              onSelected: (_) => setState(() => calendarWeek = false),
            ),
            ChoiceChip(
              label: Text(context.tr('week')),
              selected: calendarWeek,
              onSelected: (_) => setState(() => calendarWeek = true),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Panel(
          padding: const EdgeInsets.all(8),
          child: LayoutBuilder(
            builder: (c, box) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: box.maxWidth < 336 ? 336 : box.maxWidth,
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisExtent: 54,
                  ),
                  itemCount: calendarWeek ? 7 : days + offset,
                  itemBuilder: (c, index) {
                    final day = calendarWeek
                        ? (selectedDay ?? start)
                              .subtract(
                                Duration(
                                  days:
                                      ((selectedDay ?? start).weekday -
                                          (ref.read(
                                                    formatPreferencesProvider,
                                                  )['week_start'] ==
                                                  'sunday'
                                              ? 7
                                              : 1) +
                                          7) %
                                      7,
                                ),
                              )
                              .add(Duration(days: index))
                        : index < offset
                        ? null
                        : DateTime(month.year, month.month, index - offset + 1);
                    if (day == null) return const SizedBox.shrink();
                    final types = events
                        .where((e) => e['date'] == isoDay(day))
                        .map((e) => e['event_type'] as String)
                        .toSet();
                    return TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor:
                            selectedDay != null &&
                                isoDay(selectedDay!) == isoDay(day)
                            ? MizonColors.primary.withValues(alpha: .1)
                            : null,
                      ),
                      onPressed: () => setState(() => selectedDay = day),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${day.day}'),
                          const SizedBox(height: 4),
                          if (types.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final type in types.take(3))
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    child: Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: switch (type) {
                                          'income' => MizonColors.income,
                                          'expense' => MizonColors.expense,
                                          'debt' ||
                                          'loan' => MizonColors.warning,
                                          _ => MizonColors.primary,
                                        },
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        SectionTitle(
          selectedDay == null ? 'calendar' : 'today',
          onTap: () => context.push(
            '/add',
            extra: {'date': isoDay(selectedDay ?? DateTime.now())},
          ),
        ),
        if (visible.isEmpty)
          EmptyState(
            icon: 'calendar',
            onAdd: () => context.push(
              '/add',
              extra: {'date': isoDay(selectedDay ?? DateTime.now())},
            ),
          )
        else
          for (final event in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: MIcon(switch (event['event_type']) {
                    'debt' => 'debt',
                    'loan' => 'credit',
                    'subscription' => 'subscription',
                    _ => 'calendar',
                  }, color: MizonColors.primary),
                  title: Text(event['title'] as String),
                  subtitle: Text(
                    '${event['date']} · ${context.tr(event['event_type'] as String)}',
                  ),
                  onTap: () => context.push(
                    event['happened_at'] == null
                        ? '/module/${switch (event['event_type']) {
                            'debt' => 'debts',
                            'loan' => 'credits',
                            'subscription' => 'subscriptions',
                            'saving' => 'savings',
                            _ => 'recurring',
                          }}'
                        : '/transaction/${event['id']}',
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget achievements(List<DbRow> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DataView(
        future: repo.habitSummary(),
        builder: (summary) => Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${context.tr('level')} ${summary['level']}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text('${context.tr('transactions')}: ${summary['transactions']}'),
              const SizedBox(height: 8),
              Text(
                '${context.tr('recordedNoExpense')}: ${summary['noExpenseDays']}',
              ),
              const SizedBox(height: 8),
              Text('${context.tr('education')}: ${summary['lessons']} / 6'),
              const SizedBox(height: 8),
              Text(
                '${context.tr('budgetsMet')}: ${summary['budgetsMet']} / ${summary['budgets']}',
              ),
              const SizedBox(height: 12),
              Text(context.tr('habitExplain')),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () =>
                    runAction(context, () => repo.checkIn(DateTime.now())),
                child: Text(context.tr('dailyCheckIn')),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 18),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MIcon('medal', color: MizonColors.warning, size: 36),
            const SizedBox(height: 16),
            Text(
              context.tr('achievements'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            Text(context.tr('localOnly')),
          ],
        ),
      ),
      const SizedBox(height: 18),
      if (rows.isEmpty)
        EmptyState(icon: 'medal', onAdd: () => context.push('/add'))
      else
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              child: ListTile(
                leading: const MIcon('medal', color: MizonColors.warning),
                title: Text(
                  (row['achievement_key'] as String).startsWith('transactions_')
                      ? '${(row['achievement_key'] as String).split('_').last} ${context.tr('transactions')}'
                      : (row['achievement_key'] as String).startsWith(
                          'challenge_',
                        )
                      ? '${context.tr('challenge')} ${(row['achievement_key'] as String).split('_').last}'
                      : context.tr(row['achievement_key'] as String),
                ),
                subtitle: Text(
                  isoDay(
                    DateTime.fromMillisecondsSinceEpoch(
                      number(row, 'unlocked_at'),
                    ),
                  ),
                ),
              ),
            ),
          ),
      const SectionTitle('financialRecords'),
      DataView(
        future: repo.financialRecords(),
        builder: (records) => Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final key in [
                'bestMonthIncome',
                'peakSavings',
                'largestContribution',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    '${context.tr(key)}: ${Money(number(records, key), records['currency'] as Currency).format()}',
                  ),
                ),
              Text(
                '${context.tr('longestCheckInStreak')}: ${records['longestCheckInStreak']} ${context.tr('days')}',
              ),
            ],
          ),
        ),
      ),
      SectionTitle('challenge', onTap: add),
      DataView(
        future: repo.records('challenges'),
        builder: (challenges) => Column(
          children: [
            for (final challenge in challenges)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        challenge['name'] as String,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${challenge['start_date']} — ${challenge['end_date']}',
                      ),
                      const SizedBox(height: 10),
                      DataView(
                        future: repo.challengeStatus(challenge),
                        builder: (progress) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LinearProgressIndicator(
                              value: progress.percentage / 100,
                            ),
                            const SizedBox(height: 10),
                            FutureBuilder(
                              future: repo.baseCurrency(),
                              builder: (c, s) => !s.hasData
                                  ? const SizedBox.shrink()
                                  : Text(
                                      '${Money(progress.saved, s.data!).format()} / ${Money(progress.target, s.data!).format()}',
                                    ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${progress.elapsedDays} / ${progress.totalDays} · ${progress.completed
                                  ? context.tr('completed')
                                  : progress.expired
                                  ? context.tr('overdue')
                                  : context.tr('active')}',
                            ),
                            const SizedBox(height: 8),
                            Text(context.tr('challengeExplain')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
