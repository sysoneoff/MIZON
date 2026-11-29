import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/components.dart';

class CreditCalculatorPage extends ConsumerStatefulWidget {
  const CreditCalculatorPage({super.key});
  @override
  ConsumerState<CreditCalculatorPage> createState() => _CreditCalculatorState();
}

class _CreditCalculatorState extends ConsumerState<CreditCalculatorPage> {
  List<LoanInstallment> schedule = [];
  Currency currency = Currency.uzs;
  Future<void> calculate() async {
    final currencies = await ref
        .read(repositoryProvider)
        .db
        .rows('SELECT * FROM currencies');
    if (!mounted) return;
    final fields = await recordForm(context, 'calculator', [
      FieldSpec(
        'currency',
        'currencies',
        options: {
          for (final row in currencies)
            row['code'] as String: row['code'] as String,
        },
        initial: currency.code,
      ),
      const FieldSpec('principal', 'principal', kind: 'money'),
      const FieldSpec('down', 'downPayment', kind: 'money', initial: '0'),
      const FieldSpec('rate', 'annualRate', kind: 'money', initial: '0'),
      const FieldSpec('months', 'months', kind: 'number', initial: '12'),
      FieldSpec(
        'method',
        'credits',
        options: {
          'annuity': context.tr('annuity'),
          'differentiated': context.tr('differentiated'),
        },
      ),
      FieldSpec(
        'date',
        'deadline',
        kind: 'date',
        initial: isoDay(addMonths(civil(DateTime.now()), 1)),
      ),
      const FieldSpec('fee', 'fee', kind: 'money', initial: '0'),
    ]);
    if (fields == null) return;
    final selected = await ref
        .read(repositoryProvider)
        .currency(fields['currency'] as String);
    final result = const CreditEngine().schedule(
      principal: Money.parse(fields['principal'] as String, selected).minor,
      downPayment: Money.parse(fields['down'] as String, selected).minor,
      months: int.parse(fields['months'] as String),
      annualPercent: DecimalRatio.parse(fields['rate'] as String),
      firstDue: DateTime.parse(fields['date'] as String),
      method: LoanMethod.values.byName(fields['method'] as String),
      monthlyFee: Money.parse(fields['fee'] as String, selected).minor,
    );
    if (mounted) {
      setState(() {
        currency = selected;
        schedule = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PageLayout(
    title: 'calculator',
    actions: [
      IconButton(
        tooltip: context.tr('edit'),
        onPressed: () => runAction(context, calculate, success: false),
        icon: const MIcon('edit'),
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (schedule.isEmpty)
          EmptyState(
            icon: 'credit',
            onAdd: () => runAction(context, calculate, success: false),
          )
        else ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('principal')),
                const SizedBox(height: 8),
                AmountText(
                  schedule.fold(0, (sum, p) => bounded(sum + p.principal)),
                  currency,
                ),
                const SizedBox(height: 16),
                Text(context.tr('interest')),
                const SizedBox(height: 8),
                AmountText(
                  schedule.fold(0, (sum, p) => bounded(sum + p.interest)),
                  currency,
                ),
                const SizedBox(height: 16),
                Text(context.tr('fee')),
                const SizedBox(height: 8),
                AmountText(
                  schedule.fold(0, (sum, p) => bounded(sum + p.fee)),
                  currency,
                ),
              ],
            ),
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
                      '#${part.number} · ${context.dateLabel(isoDay(part.due))}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    AmountText(part.total, currency),
                    const SizedBox(height: 12),
                    Text(
                      '${context.tr('principal')}: ${context.moneyLabel(Money(part.principal, currency))}',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${context.tr('interest')}: ${context.moneyLabel(Money(part.interest, currency))}',
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    ),
  );
}
