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

class AnalyticsPage extends ConsumerStatefulWidget {
  const AnalyticsPage({super.key});
  @override
  ConsumerState<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends ConsumerState<AnalyticsPage> {
  DateTimeRange range = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month),
    end: DateTime.now(),
  );
  String chart = 'area';
  bool pie = false;
  Future<DbRow> load(MizonRepository repo) async {
    final base = await repo.baseCurrency(),
        totals = await repo.totals(range.start, range.end),
        flows = await repo.flows(range.start, range.end);
    final stats = await repo.categoryStats(range.start, range.end),
        profile = await repo.profile(),
        worth = await repo.netWorth();
    final days = range.end.difference(range.start).inDays + 1;
    final previous = await repo.totals(
      range.start.subtract(Duration(days: days)),
      range.start.subtract(const Duration(days: 1)),
    );
    final since = DateTime.fromMillisecondsSinceEpoch(
      number(profile, 'created_at'),
    );
    final history = await repo.flows(
      DateTime.now().subtract(const Duration(days: 90)),
      DateTime.now(),
    );
    final observed = civil(DateTime.now()).difference(civil(since)).inDays + 1;
    int balance = 0;
    bool hasRate = true;
    try {
      balance = await repo.totalBalance();
    } on MissingRate {
      hasRate = false;
    }
    final projection = hasRate
        ? const FinanceEngine().forecast(
            history
                .map(
                  (f) => DailyFlow(
                    DateTime.parse(f['local_date'] as String),
                    number(f, 'income_minor'),
                    number(f, 'expense_minor'),
                  ),
                )
                .toList(),
            balance: balance,
            today: DateTime.now(),
            trackingSince: since,
          )
        : null;
    final expenseSamples = await repo.db.rows(
      "SELECT sum(e.book_minor) amount FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id JOIN accounts a ON a.id=e.account_id WHERE t.profile_id=? AND t.status='posted' AND a.kind='expense' AND t.local_date BETWEEN ? AND ? GROUP BY t.id HAVING amount>0",
      [repo.scope, isoDay(range.start), isoDay(range.end)],
    );
    final insights = const FinanceEngine().explain(
      income: number(totals, 'income'),
      expense: number(totals, 'expense'),
      previousExpense: number(previous, 'expense'),
      observedDays: observed,
      expenseAmounts: expenseSamples.map((s) => number(s, 'amount')).toList(),
    );
    final health = await repo.financialHealth(),
        extended = await repo.extendedAnalytics(range.start, range.end);
    return {
      'base': base,
      'totals': totals,
      'flows': flows,
      'stats': stats,
      'worth': worth,
      'previous': previous,
      'projection': projection,
      'insights': insights,
      'health': health,
      'extended': extended,
    };
  }

  List<Widget> analyticsDetails(DbRow data, Currency base) {
    final extra = data['extended'] as DbRow, totals = data['totals'] as DbRow;
    final income = number(totals, 'income'),
        expense = number(totals, 'expense');
    return [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${context.tr('savingRatio')}: ${income <= 0 ? context.tr('noHistory') : '${const FinanceEngine().retainedIncomePercent(income, expense).toString()}%'}',
            ),
            const SizedBox(height: 12),
            for (final key in ['essential', 'optional', 'unclassified'])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${context.tr(key)}: ${Money(number(extra, key), base).format()}',
                ),
              ),
            Text(
              context.tr('classificationExplain'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      for (final spec in [
        ('incomeSources', 'sources'),
        ('wallets', 'wallets'),
        ('largestExpenses', 'largest'),
      ]) ...[
        SectionTitle(spec.$1),
        Panel(
          child: Column(
            children: [
              if ((extra[spec.$2] as List).isEmpty) Text(context.tr('empty')),
              for (final row in (extra[spec.$2] as List).cast<DbRow>())
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    context.categoryText(
                      (row['name'] ?? row['title']) as String,
                    ),
                  ),
                  subtitle: Text(Money(number(row, 'amount'), base).format()),
                  onTap: spec.$2 == 'largest'
                      ? () => context.push('/transaction/${row['id']}')
                      : spec.$2 == 'wallets'
                      ? () => context.go(
                          '/transactions?wallet=${row['id']}&from=${isoDay(range.start)}&to=${isoDay(range.end)}',
                        )
                      : null,
                ),
            ],
          ),
        ),
      ],
      const SectionTitle('repeatedExpenses'),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('frequencyExplain')),
            const SizedBox(height: 12),
            if (extra['frequencyLimited'] == true)
              Text(context.tr('shorterPeriod'))
            else if ((extra['repeated'] as List).isEmpty)
              Text(context.tr('noHistory')),
            for (final item
                in (extra['repeated'] as List).cast<RepeatedExpense>().take(8))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item.title),
                subtitle: Text(
                  '${Money(item.minor, Currency(item.currency, item.decimals)).format()} · ${item.count} × · ${item.intervalDays} ${context.tr('days')}',
                ),
              ),
          ],
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider);
    ref.watch(
      changesProvider.select(
        (_) => repo.revisionFor('finance') + repo.revisionFor('planning'),
      ),
    );
    return PageLayout(
      title: 'analytics',
      actions: [
        IconButton(
          tooltip: context.tr('reports'),
          onPressed: () => context.push('/module/reports'),
          icon: const MIcon('report'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(1900),
                lastDate: DateTime(2200),
                initialDateRange: range,
              );
              if (picked != null) setState(() => range = picked);
            },
            icon: const MIcon('calendar', size: 18),
            label: Text('${isoDay(range.start)} — ${isoDay(range.end)}'),
          ),
          const SizedBox(height: 20),
          DataView(
            future: repo.cachedQuery(
              'analytics:${isoDay(range.start)}:${isoDay(range.end)}',
              () => load(repo),
            ),
            retry: () {
              repo.invalidateQueries();
              setState(() {});
            },
            builder: (data) {
              final base = data['base'] as Currency,
                  totals = data['totals'] as DbRow;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                  const SectionTitle('cashflow'),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final key in ['area', 'line', 'bar'])
                              ChoiceChip(
                                label: Text(key.toUpperCase()),
                                selected: chart == key,
                                onSelected: (_) => setState(() => chart = key),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        FlowChart(
                          currencyDecimals: base.decimals,
                          flows: data['flows'] as List<DbRow>,
                          bar: chart == 'bar',
                          area: chart == 'area',
                          onTap: () => context.go(
                            '/transactions?from=${isoDay(range.start)}&to=${isoDay(range.end)}',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${context.tr('netFlow')}: ${Money(number(totals, 'net'), base).format()}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${context.tr('history')}: ${Money(number(data['previous'] as DbRow, 'expense'), base).format()}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SectionTitle('spending'),
                  Panel(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            ChoiceChip(
                              label: const Text('Donut'),
                              selected: !pie,
                              onSelected: (_) => setState(() => pie = false),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Pie'),
                              selected: pie,
                              onSelected: (_) => setState(() => pie = true),
                            ),
                          ],
                        ),
                        SpendingChart(
                          categories: data['stats'] as List<DbRow>,
                          pie: pie,
                          onCategory: (id) => context.go(
                            '/transactions?${id == null ? '' : 'category=$id&'}from=${isoDay(range.start)}&to=${isoDay(range.end)}',
                          ),
                        ),
                        for (final stat in data['stats'] as List<DbRow>)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Color(
                                  number(stat, 'color') == 0
                                      ? 0xff94a3b8
                                      : number(stat, 'color'),
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                            title: Text(
                              context.categoryText(
                                stat['name'] as String? ?? 'other',
                              ),
                            ),
                            trailing: AmountText(
                              number(stat, 'amount'),
                              base,
                              size: 13,
                            ),
                            onTap: () => context.go(
                              '/transactions?${stat['id'] == null ? '' : 'category=${stat['id']}&'}from=${isoDay(range.start)}&to=${isoDay(range.end)}',
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SectionTitle('details'),
                  ...analyticsDetails(data, base),
                  const SectionTitle('forecast'),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (data['projection'] == null)
                          Text(context.tr('noHistory'))
                        else ...[
                          Text(context.tr('projectedBalance')),
                          const SizedBox(height: 8),
                          AmountText(
                            (data['projection'] as FinanceProjection)
                                .projectedBalance,
                            base,
                            size: 24,
                          ),
                          const SizedBox(height: 12),
                          Text(context.tr('projectedExpense')),
                          const SizedBox(height: 8),
                          AmountText(
                            (data['projection'] as FinanceProjection)
                                .projectedExpense,
                            base,
                            size: 18,
                          ),
                          if ((data['projection'] as FinanceProjection)
                                  .depletionDate !=
                              null) ...[
                            const SizedBox(height: 12),
                            Text(
                              '${context.tr('depletionDate')}: ${isoDay((data['projection'] as FinanceProjection).depletionDate!)}',
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            context.tr('forecastMethod'),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          context.tr('financialHealth'),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          data['health'] == null
                              ? context.tr('noHistory')
                              : '${data['health']} / 100',
                        ),
                      ],
                    ),
                  ),
                  const SectionTitle('insights'),
                  for (final insight in data['insights'] as List<Insight>)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Panel(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const MIcon(
                              'analytics',
                              color: MizonColors.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                insight.key == 'more_history'
                                    ? context.tr('noHistory')
                                    : '${context.tr('insight_${insight.key}')}\n${insight.values.entries.map((v) => '${context.tr(v.key)}: ${v.key == 'count' ? v.value : Money(v.value, base).format()}').join(' · ')}',
                                style: const TextStyle(height: 1.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SectionTitle('netWorth'),
                  Panel(
                    child: AmountText(data['worth'] as int, base, size: 26),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
