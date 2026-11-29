import 'package:fl_chart/fl_chart.dart';
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import '../database/repository.dart';
import '../l10n/strings.dart';
import '../theme/design_system.dart';

class FlowChart extends StatelessWidget {
  final List<DbRow> flows;
  final bool area, bar;
  final int currencyDecimals;
  final VoidCallback? onTap;
  const FlowChart({
    super.key,
    required this.flows,
    this.area = true,
    this.bar = false,
    this.currencyDecimals = 2,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    if (flows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(context.tr('noHistory'), textAlign: TextAlign.center),
      );
    }
    final plotted = flows.length <= 120
        ? flows
        : [
            for (final index in const FinanceEngine().downsample(
              List.generate(flows.length, (i) => i),
              120,
            ))
              flows[index],
          ];
    final scale = Currency('', currencyDecimals).factor.toDouble();
    final income = plotted
            .map((r) => number(r, 'income_minor') / scale)
            .toList(),
        expense = plotted
            .map((r) => number(r, 'expense_minor') / scale)
            .toList();
    final duration = Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 200,
    );
    final maxValue =
        [...income, ...expense].fold<double>(1, (a, b) => a > b ? a : b) * 1.2;
    final grid = FlGridData(
      show: true,
      drawVerticalLine: false,
      horizontalInterval: maxValue / 4,
      getDrawingHorizontalLine: (v) => FlLine(
        color: Theme.of(context).dividerColor.withValues(alpha: .1),
        strokeWidth: 1,
        dashArray: [4, 4],
      ),
    );
    final titles = FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 30,
          interval: (plotted.length / 4).ceilToDouble().clamp(1, 100000),
          getTitlesWidget: (value, meta) {
            final i = value.toInt();
            if (i < 0 || i >= plotted.length) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                (plotted[i]['local_date'] as String).substring(5),
                style: const TextStyle(fontSize: 10),
              ),
            );
          },
        ),
      ),
    );
    return Semantics(
      label: context.tr('cashflow'),
      child: SizedBox(
        height: 180,
        child: bar
            ? BarChart(
                BarChartData(
                  gridData: grid,
                  titlesData: titles,
                  borderData: FlBorderData(show: false),
                  maxY: maxValue,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchCallback: (event, response) {
                      if (event is FlTapUpEvent) onTap?.call();
                    },
                  ),
                  barGroups: List.generate(
                    plotted.length,
                    (i) => BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: income[i],
                          color: MizonColors.income,
                          width: plotted.length > 30 ? 2 : 6,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        BarChartRodData(
                          toY: expense[i],
                          color: MizonColors.expense,
                          width: plotted.length > 30 ? 2 : 6,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ],
                    ),
                  ),
                ),
                duration: duration,
              )
            : LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxValue,
                  gridData: grid,
                  titlesData: titles,
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    enabled: true,
                    touchCallback: (event, response) {
                      if (event is FlTapUpEvent) onTap?.call();
                    },
                  ),
                  lineBarsData: [
                    for (final series in [
                      (income, MizonColors.primary),
                      (expense, const Color(0xfff59e0b)),
                    ])
                      LineChartBarData(
                        spots: List.generate(
                          plotted.length,
                          (i) => FlSpot(i.toDouble(), series.$1[i]),
                        ),
                        isCurved: false,
                        barWidth: 2.5,
                        color: series.$2,
                        dotData: FlDotData(show: plotted.length == 1),
                        belowBarData: BarAreaData(
                          show: area,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              series.$2.withValues(alpha: .13),
                              series.$2.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                duration: duration,
              ),
      ),
    );
  }
}

class SpendingChart extends StatelessWidget {
  final List<DbRow> categories;
  final bool pie;
  final ValueChanged<String?>? onCategory;
  const SpendingChart({
    super.key,
    required this.categories,
    this.pie = false,
    this.onCategory,
  });
  @override
  Widget build(BuildContext context) {
    final positive = categories.where((r) => number(r, 'amount') > 0).toList();
    if (positive.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(context.tr('empty'), textAlign: TextAlign.center),
      );
    }
    final total = positive.fold(0, (a, r) => a + number(r, 'amount'));
    return Semantics(
      label: context.tr('spending'),
      child: SizedBox(
        height: 190,
        child: PieChart(
          PieChartData(
            sectionsSpace: 4,
            centerSpaceRadius: pie ? 0 : 56,
            startDegreeOffset: 270,
            sections: positive
                .map(
                  (r) => PieChartSectionData(
                    value: number(r, 'amount').toDouble(),
                    color: Color(
                      number(r, 'color') == 0 ? 0xff94a3b8 : number(r, 'color'),
                    ),
                    radius: pie ? 84 : 28,
                    title: '${number(r, 'amount') * 100 ~/ total}%',
                    showTitle: pie,
                    titleStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontSize: 11,
                    ),
                  ),
                )
                .toList(),
            pieTouchData: PieTouchData(
              touchCallback: (event, response) {
                if (event is FlTapUpEvent && response?.touchedSection != null) {
                  final i = response!.touchedSection!.touchedSectionIndex;
                  if (i >= 0 && i < positive.length) {
                    onCategory?.call(positive[i]['id'] as String?);
                  }
                }
              },
            ),
          ),
          duration: Duration(
            milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 200,
          ),
        ),
      ),
    );
  }
}
