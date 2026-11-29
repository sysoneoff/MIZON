import 'dart:convert';
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../core/database/repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/design_system.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/finance_charts.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});
  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  String period = 'month';
  DateTimeRange? customRange;
  Future<DbRow> load(MizonRepository repo) async {
    final now = DateTime.now(), today = civil(DateTime.now());
    final financialDay =
        int.tryParse(
          await repo.setting('financial_day', scope: 'app') ?? '1',
        ) ??
        1;
    final firstWeekday =
        await repo.setting('week_start', scope: 'app') == 'sunday' ? 7 : 1;
    final end = period == 'custom' ? customRange!.end : today;
    final start = switch (period) {
      'custom' => customRange!.start,
      'week' => today.subtract(
        Duration(days: (today.weekday - firstWeekday + 7) % 7),
      ),
      'year' => DateTime.utc(now.year),
      _ => DateTime.utc(
        now.year,
        now.month - (now.day < financialDay ? 1 : 0),
        financialDay,
      ),
    };
    final data = await Future.wait<Object>([
      repo.profile(),
      repo.baseCurrency(),
      repo.totals(start, end),
      repo.wallets(),
      repo.transactions(limit: 5),
      repo.flows(start, end),
      repo.records('budgets'),
      repo.records('savings_goals'),
      repo.netWorth(),
      repo.calendarEvents(today, today.add(const Duration(days: 7))),
      repo.records('debts'),
    ]);
    int? balance;
    String? rateError;
    try {
      balance = await repo.totalBalance();
    } on MissingRate catch (e) {
      rateError = e.toString();
    }
    final budgets = <DbRow>[];
    for (final budget in data[6] as List<DbRow>) {
      if (budget['archived'] == 1 ||
          (budget['start_date'] as String).compareTo(isoDay(today)) > 0 ||
          (budget['end_date'] as String).compareTo(isoDay(today)) < 0) {
        continue;
      }
      final status = await repo.budgetStatus(budget);
      budgets.add({
        ...budget,
        'remaining': status.remaining,
        'spent': status.spent,
        'safe': status.safeDaily,
      });
    }
    final goals = <DbRow>[];
    for (final goal in (data[7] as List<DbRow>).where(
      (g) => g['archived'] == 0,
    )) {
      goals.add({...goal, 'saved': await repo.goalBalance(goal)});
    }
    final health = await repo.financialHealth(),
        debtSummary = await repo.debtOverview();
    final config = await repo.setting('dashboard_widgets');
    final widgets = config == null
        ? [
            'wallets',
            'cashflow',
            'budgets',
            'savings',
            'upcoming',
            'debts',
            'financialHealth',
          ]
        : (jsonDecode(config) as List).cast<String>();
    return {
      'profile': data[0],
      'currency': data[1],
      'totals': data[2],
      'wallets': data[3],
      'recent': data[4],
      'flows': data[5],
      'budgets': budgets,
      'goals': goals,
      'netWorth': data[8],
      'events': data[9],
      'debts': data[10],
      'balance': balance,
      'rateError': rateError,
      'widgets': widgets,
      'health': health,
      'debtSummary': debtSummary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider),
        hidden = ref.watch(hiddenBalanceProvider);
    ref.watch(
      changesProvider.select(
        (_) => repo.revisionFor('finance') + repo.revisionFor('planning'),
      ),
    );
    return PageLayout(
      title: 'home',
      actions: [
        IconButton(
          tooltip: context.tr('dashboardSettings'),
          onPressed: () => context.push('/module/settings'),
          icon: const MIcon('settings'),
        ),
      ],
      child: DataView(
        future: repo.cachedQuery(
          'dashboard:$period:${customRange?.start}:${customRange?.end}',
          () => load(repo),
        ),
        retry: () {
          repo.invalidateQueries();
          setState(() {});
        },
        builder: (data) {
          final profile = data['profile'] as DbRow,
              base = data['currency'] as Currency,
              totals = data['totals'] as DbRow;
          final wallets = data['wallets'] as List<DbRow>,
              budgets = data['budgets'] as List<DbRow>,
              goals = data['goals'] as List<DbRow>;
          final enabled = (data['widgets'] as List).cast<String>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const BrandMark(size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'MIZON',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  Flexible(
                    child: TextButton.icon(
                      onPressed: () => context.push('/module/profiles'),
                      icon: const MIcon('profile', size: 17),
                      label: Text(
                        profile['name'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Panel(
                color: MizonColors.primary,
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr('balance'),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .85),
                              fontSize: 14,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: context.tr('hideBalance'),
                          onPressed: () {
                            ref.read(hiddenBalanceProvider.notifier).state =
                                !hidden;
                            repo.setSetting(
                              'hide_balance',
                              (!hidden).toString(),
                              scope: 'app',
                            );
                          },
                          icon: const MIcon(
                            'eye',
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (data['balance'] == null)
                      TextButton(
                        onPressed: () => context.push('/module/currencies'),
                        child: Text(
                          context.tr('manualRate'),
                          style: const TextStyle(color: Colors.white),
                        ),
                      )
                    else
                      AmountText(
                        data['balance'] as int,
                        base,
                        size: 32,
                        color: Colors.white,
                        hidden: hidden,
                      ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        const MIcon('shield', color: Colors.white, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr('localOnly'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          base.code,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Metric(
                      title: 'income',
                      icon: 'arrowDown',
                      amount: number(totals, 'income'),
                      currency: base,
                      color: MizonColors.income,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Metric(
                      title: 'expense',
                      icon: 'arrowUp',
                      amount: number(totals, 'expense'),
                      currency: base,
                      color: MizonColors.expense,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final action in [
                    ('income', 'arrowDown'),
                    ('transfer', 'transfer'),
                    ('parser', 'text'),
                  ])
                    ActionChip(
                      avatar: MIcon(
                        action.$2,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      label: Text(context.tr(action.$1)),
                      onPressed: () => context.push(
                        action.$1 == 'parser' ? '/parser' : '/add',
                        extra: action.$1 == 'parser'
                            ? null
                            : {'kind': action.$1},
                      ),
                    ),
                ],
              ),
              if (enabled.contains('wallets')) ...[
                SectionTitle(
                  'wallets',
                  onTap: () => context.push('/module/wallets'),
                ),
                SizedBox(
                  height:
                      136 +
                      (MediaQuery.textScalerOf(context).scale(1) - 1) * 180,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: wallets.length,
                    separatorBuilder: (c, i) => const SizedBox(width: 12),
                    itemBuilder: (c, i) {
                      final w = wallets[i];
                      return SizedBox(
                        width: 220,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => context.push('/module/wallets'),
                          child: Panel(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    MIcon(
                                      w['icon'] as String,
                                      color: Color(number(w, 'color')),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        w['name'] as String,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                AmountText(
                                  number(w, 'balance'),
                                  Currency(
                                    w['currency_code'] as String,
                                    w['currency_decimals'] as int? ?? 2,
                                  ),
                                  size: 18,
                                  hidden: hidden,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  context.tr(w['type'] as String),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              if (enabled.contains('cashflow')) ...[
                SectionTitle('cashflow', onTap: () => context.go('/analytics')),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.tr('netFlow'),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          DropdownButton<String>(
                            value: period,
                            underline: const SizedBox.shrink(),
                            items: ['week', 'month', 'year', 'custom']
                                .map(
                                  (k) => DropdownMenuItem(
                                    value: k,
                                    child: Text(
                                      context.tr(k),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) async {
                              if (v == 'custom') {
                                final range = await showDateRangePicker(
                                  context: context,
                                  firstDate: DateTime(1900),
                                  lastDate: DateTime(2200),
                                  initialDateRange: customRange,
                                );
                                if (range != null) {
                                  setState(() {
                                    customRange = range;
                                    period = v!;
                                  });
                                }
                              } else {
                                setState(() => period = v!);
                              }
                            },
                          ),
                        ],
                      ),
                      AmountText(number(totals, 'net'), base, size: 22),
                      const SizedBox(height: 20),
                      FlowChart(
                        currencyDecimals: base.decimals,
                        flows: data['flows'] as List<DbRow>,
                        onTap: () => context.go('/analytics'),
                      ),
                    ],
                  ),
                ),
              ],
              if (enabled.contains('budgets')) ...[
                SectionTitle(
                  'budgets',
                  onTap: () => context.push('/module/budgets'),
                ),
                if (budgets.isEmpty)
                  EmptyState(
                    icon: 'budget',
                    onAdd: () => context.push('/module/budgets'),
                  )
                else
                  for (final b in budgets.take(2))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    b['name'] as String,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                AmountText(
                                  number(b, 'remaining'),
                                  base,
                                  size: 14,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value:
                                    (number(b, 'spent') /
                                            number(b, 'limit_minor'))
                                        .clamp(0, 1),
                                minHeight: 8,
                                color: number(b, 'remaining') < 0
                                    ? MizonColors.expense
                                    : MizonColors.primary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${context.tr('safeDaily')}: ${Money(number(b, 'safe'), base).format()}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
              if (enabled.contains('savings')) ...[
                SectionTitle(
                  'savings',
                  onTap: () => context.push('/module/savings'),
                ),
                if (goals.isEmpty)
                  EmptyState(
                    icon: 'goal',
                    onAdd: () => context.push('/module/savings'),
                  )
                else
                  for (final g in goals.take(2))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Panel(
                        child: Row(
                          children: [
                            const MIcon(
                              'goal',
                              color: MizonColors.primary,
                              size: 28,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    g['name'] as String,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  AmountText(
                                    number(g, 'saved'),
                                    base,
                                    size: 15,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${number(g, 'saved') * 100 ~/ number(g, 'target_minor')}%',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
              if (enabled.contains('upcoming')) ...[
                SectionTitle(
                  'upcoming',
                  onTap: () => context.push('/module/calendar'),
                ),
                Panel(
                  child: Column(
                    children: [
                      for (final event
                          in (data['events'] as List<DbRow>)
                              .where(
                                (e) => [
                                  'debt',
                                  'loan',
                                  'subscription',
                                  'recurring',
                                ].contains(e['event_type']),
                              )
                              .take(4))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const MIcon(
                            'calendar',
                            color: MizonColors.primary,
                          ),
                          title: Text(event['title'] as String),
                          subtitle: Text(event['date'] as String),
                          onTap: () => context.push('/module/calendar'),
                        ),
                      if ((data['events'] as List).isEmpty)
                        Text(
                          context.tr('empty'),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
              ],
              if (enabled.contains('financialHealth')) ...[
                SectionTitle(
                  'financialHealth',
                  onTap: () => context.go('/analytics'),
                ),
                Panel(
                  child: Text(
                    data['health'] == null
                        ? context.tr('healthHistory')
                        : '${data['health']} / 100',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
              if (enabled.contains('debts')) ...[
                SectionTitle(
                  'debts',
                  onTap: () => context.push('/module/debts'),
                ),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${context.tr('borrow')}: ${Money(number(data['debtSummary'] as DbRow, 'borrowed'), base).format()}',
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${context.tr('lend')}: ${Money(number(data['debtSummary'] as DbRow, 'lent'), base).format()}',
                      ),
                    ],
                  ),
                ),
                SectionTitle('netWorth', onTap: () => context.go('/analytics')),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AmountText(
                        data['netWorth'] as int,
                        base,
                        size: 24,
                        hidden: hidden,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.tr('localOnly'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
              SectionTitle('recent', onTap: () => context.go('/transactions')),
              if ((data['recent'] as List).isEmpty)
                EmptyState(onAdd: () => context.push('/add'))
              else
                Panel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      for (final tx in data['recent'] as List<DbRow>)
                        TransactionTile(
                          row: tx,
                          onTap: () => context.push('/transaction/${tx['id']}'),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
