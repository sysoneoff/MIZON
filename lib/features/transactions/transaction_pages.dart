import 'dart:async';
import 'dart:convert';
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../core/database/repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/file_service.dart';
import '../../core/theme/design_system.dart';
import '../../core/widgets/components.dart';

class TransactionsPage extends ConsumerStatefulWidget {
  final Map<String, String> initialFilters;
  const TransactionsPage({super.key, this.initialFilters = const {}});
  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  final search = TextEditingController();
  Timer? debounce;
  Map<String, dynamic> filters = {};
  final selected = <String>{};
  bool cancelled = false, loadingMore = false;
  late Future<List<DbRow>> future;
  List<DbRow> items = [];
  @override
  void initState() {
    super.initState();
    filters = {...widget.initialFilters};
    future = load();
  }

  @override
  void dispose() {
    search.dispose();
    debounce?.cancel();
    super.dispose();
  }

  Future<List<DbRow>> load({bool more = false}) async {
    final repo = ref.read(repositoryProvider);
    final rows = await repo.transactions(
      query: search.text,
      kind: filters['kind'] as String?,
      walletId: filters['wallet'] as String?,
      categoryId: filters['category'] as String?,
      tag: filters['tag'] as String?,
      from: DateTime.tryParse(filters['from'] as String? ?? ''),
      to: DateTime.tryParse(filters['to'] as String? ?? ''),
      cancelled: cancelled,
      cursorId: more && items.isNotEmpty ? items.last['id'] as String : null,
      cursorTime: more && items.isNotEmpty
          ? number(items.last, 'happened_at')
          : null,
      minMinor: int.tryParse(filters['minMinor']?.toString() ?? ''),
      maxAmount: int.tryParse(filters['maxMinor']?.toString() ?? ''),
      oldestFirst: filters['sort'] == 'oldest',
      favorites: filters['favorite'] == true,
    );
    items = more ? [...items, ...rows] : rows;
    return items;
  }

  void reload() {
    if (mounted) setState(() => future = load());
  }

  Future<void> filter() async {
    final repo = ref.read(repositoryProvider),
        wallets = await ref.read(repositoryProvider).wallets(),
        categories = await ref.read(repositoryProvider).categories();
    if (!mounted) return;
    final result = await recordForm(context, 'filters', [
      FieldSpec(
        'kind',
        'transactions',
        options: {
          '': context.tr('all'),
          for (final k in [
            'income',
            'expense',
            'transfer',
            'refund',
            'saving',
            'borrow',
            'lend',
            'loanPayment',
          ])
            k: context.tr(k),
        },
        initial: filters['kind'] ?? '',
        required: false,
      ),
      FieldSpec(
        'wallet',
        'wallet',
        options: {
          '': context.tr('all'),
          for (final w in wallets) w['id'] as String: w['name'] as String,
        },
        initial: filters['wallet'] ?? '',
        required: false,
      ),
      FieldSpec(
        'category',
        'category',
        options: {
          '': context.tr('all'),
          for (final c in categories)
            c['id'] as String: context.categoryText(c['name'] as String),
        },
        initial: filters['category'] ?? '',
        required: false,
      ),
      FieldSpec(
        'from',
        'from',
        kind: 'date',
        initial: filters['from'],
        required: false,
      ),
      FieldSpec(
        'to',
        'to',
        kind: 'date',
        initial: filters['to'],
        required: false,
      ),
      FieldSpec('tag', 'tags', initial: filters['tag'], required: false),
      FieldSpec(
        'sort',
        'sort',
        options: {
          'newest': context.tr('newest'),
          'oldest': context.tr('oldest'),
        },
        initial: filters['sort'] ?? 'newest',
      ),
      FieldSpec(
        'favorite',
        'favorite',
        kind: 'bool',
        initial: filters['favorite'],
      ),
      const FieldSpec(
        'min',
        'min',
        kind: 'money',
        required: false,
        hint: 'nativeAmountFilter',
      ),
      const FieldSpec('max', 'max', kind: 'money', required: false),
      const FieldSpec('save', 'saveTemplate', kind: 'text', required: false),
    ]);
    if (result == null) return;
    final base = await repo.baseCurrency();
    if ((result['min'] as String).isNotEmpty) {
      result['minMinor'] = Money.parse(result['min'] as String, base).minor;
    }
    if ((result['max'] as String).isNotEmpty) {
      result['maxMinor'] = Money.parse(result['max'] as String, base).minor;
    }
    final name = result.remove('save') as String;
    result.removeWhere((k, v) => v == null || v == '' || v == false);
    filters = result;
    if (name.isNotEmpty) {
      await repo.addRecord('saved_filters', {
        'name': name,
        'data_json': jsonEncode(filters),
      });
    }
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider);
    ref.listen(changesProvider.select((_) => repo.revisionFor('finance')), (
      previous,
      next,
    ) {
      reload();
    });
    return PageLayout(
      title: 'transactions',
      scroll: false,
      actions: [
        PopupMenuButton<String>(
          tooltip: context.tr('more'),
          onSelected: (value) async {
            if (value == 'cancelled') {
              setState(() => cancelled = !cancelled);
              reload();
            }
            if (value == 'searchHistory') {
              final rows = await ref
                  .read(repositoryProvider)
                  .records('search_history', orderBy: 'searched_at DESC');
              if (!context.mounted) return;
              final id = await _pick(
                context,
                'searchHistory',
                rows.take(30).toList(),
                label: (r) => r['query'] as String,
              );
              if (id != null) {
                search.text =
                    rows.singleWhere((r) => r['id'] == id)['query'] as String;
                reload();
              }
            }
            if (value == 'savedFilters') {
              final rows = await ref
                  .read(repositoryProvider)
                  .records('saved_filters');
              if (!context.mounted) return;
              final id = await _pick(
                context,
                'savedFilters',
                rows,
                label: (r) => r['name'] as String,
              );
              if (id != null) {
                filters =
                    jsonDecode(
                          rows.singleWhere((r) => r['id'] == id)['data_json']
                              as String,
                        )
                        as DbRow;
                reload();
              }
            }
          },
          itemBuilder: (c) => [
            for (final key in ['cancelled', 'savedFilters', 'searchHistory'])
              PopupMenuItem(value: key, child: Text(context.tr(key))),
          ],
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: search,
                    decoration: InputDecoration(
                      hintText: context.tr('search'),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.all(14),
                        child: MIcon('search', size: 20),
                      ),
                    ),
                    onChanged: (_) {
                      debounce?.cancel();
                      debounce = Timer(
                        const Duration(milliseconds: 250),
                        reload,
                      );
                    },
                    onSubmitted: (value) async {
                      if (value.trim().isNotEmpty) {
                        await ref
                            .read(repositoryProvider)
                            .addRecord('search_history', {
                              'query': value.trim(),
                              'searched_at':
                                  DateTime.now().millisecondsSinceEpoch,
                            });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: context.tr('filters'),
                  onPressed: () => runAction(context, filter, success: false),
                  icon: const MIcon('filter'),
                ),
              ],
            ),
          ),
          if (filters.isNotEmpty || cancelled)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 6,
                children: [
                  for (final entry in filters.entries.where(
                    (e) => !['min', 'max'].contains(e.key),
                  ))
                    InputChip(
                      label: Text(context.tr(entry.key)),
                      onDeleted: () {
                        filters.remove(entry.key);
                        reload();
                      },
                    ),
                  if (cancelled) Chip(label: Text(context.tr('cancelled'))),
                  TextButton(
                    onPressed: () {
                      filters = {};
                      cancelled = false;
                      reload();
                    },
                    child: Text(context.tr('clear')),
                  ),
                ],
              ),
            ),
          if (selected.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text('${selected.length}'),
                  const Spacer(),
                  TextButton(
                    onPressed: () async {
                      if (!await askConfirm(context, 'cancelConfirm')) return;
                      if (!context.mounted) return;
                      await runAction(
                        context,
                        () => ref
                            .read(repositoryProvider)
                            .setTransactionStatus(
                              selected.toList(),
                              restore: cancelled,
                            ),
                      );
                      selected.clear();
                      reload();
                    },
                    child: Text(context.tr(cancelled ? 'restore' : 'cancel')),
                  ),
                  IconButton(
                    tooltip: context.tr('clear'),
                    onPressed: () => setState(selected.clear),
                    icon: const MIcon('close'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: DataView(
              future: future,
              retry: reload,
              builder: (rows) => rows.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: EmptyState(onAdd: () => context.push('/add')),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: rows.length + 1,
                      itemBuilder: (context, index) {
                        if (index == rows.length) {
                          return rows.length % 60 != 0
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  child: OutlinedButton(
                                    onPressed: loadingMore
                                        ? null
                                        : () async {
                                            setState(() => loadingMore = true);
                                            await load(more: true);
                                            if (mounted) {
                                              setState(() {
                                                loadingMore = false;
                                                future = Future.value(items);
                                              });
                                            }
                                          },
                                    child: Text(context.tr('loadMore')),
                                  ),
                                );
                        }
                        final tx = rows[index];
                        return TransactionTile(
                          row: tx,
                          selected: selected.contains(tx['id']),
                          selecting: selected.isNotEmpty,
                          onSelected: (value) => setState(() {
                            if (value) {
                              selected.add(tx['id'] as String);
                            } else {
                              selected.remove(tx['id']);
                            }
                          }),
                          onTap: () {
                            if (selected.isNotEmpty) {
                              setState(() {
                                if (!selected.add(tx['id'] as String)) {
                                  selected.remove(tx['id']);
                                }
                              });
                            } else {
                              context.push('/transaction/${tx['id']}');
                            }
                          },
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<String?> _pick(
  BuildContext context,
  String title,
  List<DbRow> rows, {
  required String Function(DbRow) label,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (c) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .75),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            context.tr(title),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: rows.length,
            itemBuilder: (c, i) => ListTile(
              minTileHeight: 58,
              title: Text(label(rows[i])),
              leading: MIcon(
                rows[i]['icon'] as String? ?? 'wallet',
                color: Color(
                  number(rows[i], 'color') == 0
                      ? 0xff315cf5
                      : number(rows[i], 'color'),
                ),
              ),
              onTap: () => Navigator.pop(c, rows[i]['id'] as String),
            ),
          ),
        ),
      ],
    ),
  ),
);

class TransactionFormPage extends ConsumerStatefulWidget {
  final DbRow? initial;
  const TransactionFormPage({super.key, this.initial});
  @override
  ConsumerState<TransactionFormPage> createState() =>
      _TransactionFormPageState();
}

class _TransactionFormPageState extends ConsumerState<TransactionFormPage> {
  final title = TextEditingController(),
      note = TextEditingController(),
      tags = TextEditingController();
  final amountController = TextEditingController();
  String kind = 'expense';
  String get amount => amountController.text.replaceAll(',', '.');
  set amount(String value) {
    amountController.text = value == '0' ? '' : value;
  }

  TextEditingValue formatAmount(TextEditingValue old, TextEditingValue next) {
    final text = next.text;
    final parts = text.split(RegExp(r'[.,]'));
    final validSyntax = RegExp(r'^\d*(?:[.,]\d*)?  bool get validAmount {
    try {
      return Money.parse(amount, currency).minor > 0;
    } on FormatException {
      return false;
    } on RangeError {
      return false;
    }
  }
  String? walletId, categoryId, targetId, memberId;
  int fee = 0;
  int? received;
  DateTime date = DateTime.now();
  final splits = <String, int>{};
  final participants = <String, int>{};
  List<DbRow> wallets = [], categories = [], members = [];
  bool loading = true, busy = false, adjustDown = false;
  bool dateConfirmed = true, rememberCategory = false;
  @override
  void initState() {
    super.initState();
    final initial = widget.initial ?? {};
    dateConfirmed = initial['dateRequired'] != true;
    kind = initial['kind'] as String? ?? 'expense';
    adjustDown =
        kind == 'adjustment' && (initial['amountMinor'] as int? ?? 0) < 0;
    title.text = initial['title'] as String? ?? '';
    note.text = initial['note'] as String? ?? '';
    tags.text = (initial['tags'] as List? ?? []).join(', ');
    walletId = initial['walletId'] as String?;
    categoryId = initial['categoryId'] as String?;
    targetId = initial['targetWalletId'] as String?;
    memberId = initial['memberId'] as String?;
    date =
        DateTime.tryParse(initial['date'] as String? ?? '') ?? DateTime.now();
    if (initial['amountMinor'] is int) {
      amount = Money(initial['amountMinor'] as int, Currency.uzs).decimal;
    }
    if (initial['participants'] is Map) {
      participants.addAll(
        (initial['participants'] as Map).map(
          (k, v) => MapEntry(k as String, v as int),
        ),
      );
    }
    fee = initial['feeMinor'] as int? ?? 0;
    received = initial['receivedMinor'] as int?;
    if (initial['splits'] is Map) {
      splits.addAll(
        (initial['splits'] as Map).map(
          (k, v) => MapEntry(k as String, v as int),
        ),
      );
    }
    initialize();
  }

  Future<void> initialize() async {
    final repo = ref.read(repositoryProvider);
    await runAction(context, () async {
      wallets = await repo.wallets();
      categories = await repo.categories();
      members = await repo.records('profile_members');
      walletId ??= wallets.firstOrNull?['id'] as String?;
      if (categoryId != null) {
        categoryId =
            await repo.setting('category_merge.$categoryId') ?? categoryId;
      }
      if (widget.initial?['currency'] != null) {
        walletId =
            wallets
                    .where(
                      (w) => w['currency_code'] == widget.initial!['currency'],
                    )
                    .firstOrNull?['id']
                as String?;
      }
      if (widget.initial?['amountMinor'] is int) {
        amount = Money(
          (widget.initial!['amountMinor'] as int).abs(),
          currency,
        ).decimal;
      }
      if (categoryId == null && widget.initial?['categoryKey'] != null) {
        categoryId = await repo.categoryId(
          widget.initial!['categoryKey'] as String,
          type: kind == 'income' ? 'income' : 'expense',
        );
      }
    }, success: false);
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    title.dispose();
    note.dispose();
    tags.dispose();
    amountController.dispose();
    super.dispose();
  }

  Currency get currency => Currency(
    wallets.where((w) => w['id'] == walletId).firstOrNull?['currency_code']
            as String? ??
        widget.initial?['currency'] as String? ??
        'UZS',
    wallets.where((w) => w['id'] == walletId).firstOrNull?['currency_decimals']
            as int? ??
        2,
  );
  String walletLabel(String? id) =>
      wallets.where((w) => w['id'] == id).firstOrNull?['name'] as String? ??
      context.tr('wallet');
  Currency get targetCurrency {
    final row = wallets.where((w) => w['id'] == targetId).firstOrNull;
    return Currency(
      row?['currency_code'] as String? ?? currency.code,
      row?['currency_decimals'] as int? ?? currency.decimals,
    );
  }

  Future<void> save({
    bool duplicate = false,
    bool limitsApproved = false,
  }) async {
    if (walletId == null || !validAmount) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    final repo = ref.read(repositoryProvider);
    try {
      if (!dateConfirmed) {
        throw ArgumentError('Choose and confirm the transaction date');
      }
      final value = Money.parse(amount, currency).minor;
      final input = TransactionInput(
        kind: kind,
        title: title.text.trim().isEmpty
            ? context.categoryText(
                categories
                            .where((c) => c['id'] == categoryId)
                            .firstOrNull?['name']
                        as String? ??
                    kind,
              )
            : title.text.trim(),
        walletId: walletId!,
        categoryId: categoryId,
        amountMinor: adjustDown ? -value : value,
        date: date,
        targetWalletId: targetId,
        feeMinor: fee,
        receivedMinor: received,
        note: note.text.trim(),
        tags: tags.text
            .split(',')
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toList(),
        memberId: memberId,
        splits: splits,
        participants: participants,
        replacesId: widget.initial?['replacesId'] as String?,
      );
      if (!limitsApproved) {
        final warnings = await repo.memberLimitWarnings(input);
        if (warnings.isNotEmpty) {
          if (!mounted) return;
          if (!await askConfirm(
            context,
            'memberLimitWarning',
            detail: warnings
                .map(
                  (m) =>
                      '${m['name']}: ${Money(number(m, 'projected'), m['currency'] as Currency).format()} / ${Money(number(m, 'limit_minor'), m['currency'] as Currency).format()}',
                )
                .join('\n'),
          )) {
            return;
          }
          limitsApproved = true;
        }
      }
      if (!duplicate && await repo.possibleDuplicate(input)) {
        if (!mounted) return;
        if (await askConfirm(context, 'duplicate')) {
          if (mounted) {
            setState(() => busy = false);
            await save(duplicate: true, limitsApproved: limitsApproved);
          }
        }
        return;
      }
      if (date.isAfter(DateTime.now())) {
        if (!['income', 'expense'].contains(kind) || input.replacesId != null) {
          throw ArgumentError('Schedule an income or expense separately');
        }
        await repo.addRecord('recurring_rules', {
          'name': input.title,
          'frequency': 'daily',
          'interval': 1,
          'start_date': isoDay(date),
          'end_date': isoDay(date),
          'auto_post': 0,
          'data_json': jsonEncode(input.toJson()),
        });
      } else {
        await repo.saveTransaction(
          input,
          allowDuplicate: duplicate,
          rememberCategory: rememberCategory,
        );
      }
      if (mounted) context.pop(true);
    } on MissingRate catch (error) {
      if (!mounted) return;
      final fields = await recordForm(context, 'manualRate', [
        FieldSpec('rate', 'rate', kind: 'money', hint: 'manualRate'),
      ]);
      if (fields != null) {
        await repo.addRate(
          error.from,
          error.to,
          fields['rate'] as String,
          DateTime.parse(error.date),
        );
        if (mounted) {
          setState(() => busy = false);
          await save(duplicate: duplicate, limitsApproved: limitsApproved);
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error')}: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageLayout(
    title: 'quickAdd',
    actions: [
      IconButton(
        tooltip: context.tr('wallets'),
        icon: const MIcon('wallet'),
        onPressed: () async {
          await context.push('/module/wallets');
          if (mounted) await initialize();
        },
      ),
      TextButton.icon(
        onPressed: () => context.push('/parser'),
        icon: const MIcon('text', size: 18),
        label: Text(context.tr('parser')),
      ),
    ],
    child: loading
        ? const Center(child: CircularProgressIndicator())
        : wallets.isEmpty
        ? EmptyState(onAdd: () => context.push('/module/wallets'))
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final k in [
                    'expense',
                    'income',
                    'transfer',
                    'refund',
                    'adjustment',
                  ])
                    ChoiceChip(
                      label: Text(context.tr(k)),
                      selected: kind == k,
                      onSelected: (_) => setState(() {
                        kind = k;
                        categoryId = null;
                        splits.clear();
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Semantics(
                label: context.tr('amount'),
                value: '$amount ${currency.code}',
                child: Panel(
                  child: Column(
                    children: [
                      Text(
                        currency.code,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('transactionAmount'),
                        controller: amountController,
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: currency.decimals > 0,
                        ),
                        textInputAction: TextInputAction.done,
                        enabled: !busy,
                        inputFormatters: [
                          TextInputFormatter.withFunction(formatAmount),
                        ],
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: context.tr('amount'),
                          hintText: '0',
                          prefixText: adjustDown ? '−' : null,
                        ),
                        style: TextStyle(
                          fontSize: amount.length > 12 ? 28 : 44,
                          fontWeight: FontWeight.w700,
                          fontFeatures: moneyFeatures,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (kind == 'adjustment')
                        SwitchListTile.adaptive(
                          title: Text(context.tr('withdraw')),
                          value: adjustDown,
                          onChanged: (v) => setState(() => adjustDown = v),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Column(
                  children: [
                    ListTile(
                      leading: const MIcon(
                        'wallet',
                        color: MizonColors.primary,
                      ),
                      title: Text(walletLabel(walletId)),
                      subtitle: Text(context.tr('wallet')),
                      trailing: const MIcon('chevron', size: 18),
                      onTap: () async {
                        final chosen = await _pick(
                          context,
                          'wallet',
                          wallets,
                          label: (w) => '${w['name']} · ${w['currency_code']}',
                        );
                        if (chosen != null) {
                          setState(() {
                            final oldCode = currency.code;
                            walletId = chosen;
                            if (oldCode != currency.code) {
                              amount = '0';
                              fee = 0;
                              received = null;
                              splits.clear();
                              participants.clear();
                            }
                          });
                        }
                      },
                    ),
                    if (kind != 'transfer' && kind != 'adjustment')
                      ListTile(
                        leading: const MIcon(
                          'category',
                          color: MizonColors.primary,
                        ),
                        title: Text(
                          context.categoryText(
                            categories
                                        .where((c) => c['id'] == categoryId)
                                        .firstOrNull?['name']
                                    as String? ??
                                'category',
                          ),
                        ),
                        subtitle: splits.isEmpty
                            ? null
                            : Text('${splits.length} ${context.tr('split')}'),
                        trailing: const MIcon('chevron', size: 18),
                        onTap: () async {
                          final chosen = await _pick(
                            context,
                            'category',
                            categories
                                .where(
                                  (c) =>
                                      c['type'] ==
                                      (kind == 'income' ? 'income' : 'expense'),
                                )
                                .toList(),
                            label: (c) =>
                                context.categoryText(c['name'] as String),
                          );
                          if (chosen != null) {
                            setState(() => categoryId = chosen);
                          }
                        },
                      ),
                    if (kind == 'transfer') ...[
                      ListTile(
                        leading: const MIcon(
                          'transfer',
                          color: MizonColors.primary,
                        ),
                        title: Text(walletLabel(targetId)),
                        subtitle: Text(context.tr('destination')),
                        trailing: const MIcon('chevron', size: 18),
                        onTap: () async {
                          final chosen = await _pick(
                            context,
                            'destination',
                            wallets.where((w) => w['id'] != walletId).toList(),
                            label: (w) =>
                                '${w['name']} · ${w['currency_code']}',
                          );
                          if (chosen != null) setState(() => targetId = chosen);
                        },
                      ),
                      ListTile(
                        leading: const MIcon('currency'),
                        title: Text(context.tr('fee')),
                        subtitle: Text(Money(fee, currency).format()),
                        onTap: () async {
                          final fields = await recordForm(context, 'transfer', [
                            FieldSpec(
                              'fee',
                              'fee',
                              kind: 'money',
                              initial: Money(fee, currency).decimal,
                            ),
                            FieldSpec(
                              'received',
                              'received',
                              kind: 'money',
                              required: false,
                              initial: received == null
                                  ? ''
                                  : Money(received!, targetCurrency).decimal,
                            ),
                          ]);
                          if (fields != null) {
                            setState(() {
                              fee = Money.parse(
                                fields['fee'] as String,
                                currency,
                              ).minor;
                              received = (fields['received'] as String).isEmpty
                                  ? null
                                  : Money.parse(
                                      fields['received'] as String,
                                      targetCurrency,
                                    ).minor;
                            });
                          }
                        },
                      ),
                    ],
                    ListTile(
                      leading: const MIcon('calendar'),
                      title: Text(isoDay(date)),
                      subtitle: Text(context.tr('date')),
                      trailing: const MIcon('chevron', size: 18),
                      onTap: () async {
                        final day = await showDatePicker(
                          context: context,
                          initialDate: date,
                          firstDate: DateTime(1900),
                          lastDate: DateTime(2200),
                        );
                        if (day == null || !context.mounted) return;
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(date),
                        );
                        if (time != null) {
                          dateConfirmed = true;
                          setState(
                            () => date = DateTime(
                              day.year,
                              day.month,
                              day.day,
                              time.hour,
                              time.minute,
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: title,
                decoration: InputDecoration(labelText: context.tr('name')),
                maxLength: 500,
              ),
              const SizedBox(height: 8),
              ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                title: Text(context.tr('more')),
                children: [
                  TextField(
                    controller: note,
                    decoration: InputDecoration(labelText: context.tr('note')),
                    maxLines: 3,
                    maxLength: 2000,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tags,
                    decoration: InputDecoration(
                      labelText: context.tr('tags'),
                      hintText: context.tr('tagHint'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (members.isNotEmpty)
                    ListTile(
                      title: Text(context.tr('member')),
                      subtitle: Text(
                        members
                                    .where((m) => m['id'] == memberId)
                                    .firstOrNull?['name']
                                as String? ??
                            context.tr('all'),
                      ),
                      onTap: () async {
                        final chosen = await _pick(
                          context,
                          'member',
                          members,
                          label: (m) => m['name'] as String,
                        );
                        if (chosen != null) setState(() => memberId = chosen);
                      },
                    ),
                  if (members.isNotEmpty &&
                      ['expense', 'refund'].contains(kind))
                    OutlinedButton(
                      onPressed: () async {
                        final values =
                            await recordForm(context, 'splitPeople', [
                              for (final member in members)
                                FieldSpec(
                                  member['id'] as String,
                                  member['name'] as String,
                                  kind: 'money',
                                  required: false,
                                  initial: participants[member['id']] == null
                                      ? ''
                                      : Money(
                                          participants[member['id']]!,
                                          currency,
                                        ).decimal,
                                ),
                            ]);
                        if (values != null) {
                          setState(() {
                            participants.clear();
                            for (final item in values.entries) {
                              if ((item.value as String).isNotEmpty) {
                                participants[item.key] = Money.parse(
                                  item.value as String,
                                  currency,
                                ).minor;
                              }
                            }
                          });
                        }
                      },
                      child: Text(context.tr('splitPeople')),
                    ),
                  if (['expense', 'income', 'refund'].contains(kind))
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('rememberCategory')),
                      value: rememberCategory,
                      onChanged: (value) =>
                          setState(() => rememberCategory = value),
                    ),
                  if (kind == 'expense')
                    OutlinedButton(
                      onPressed: () async {
                        final expense = categories
                            .where((c) => c['type'] == 'expense')
                            .toList();
                        final fields = await recordForm(context, 'split', [
                          for (final category in expense)
                            FieldSpec(
                              category['id'] as String,
                              context.categoryText(category['name'] as String),
                              kind: 'money',
                              required: false,
                              initial: splits[category['id']] == null
                                  ? ''
                                  : Money(
                                      splits[category['id']]!,
                                      currency,
                                    ).decimal,
                            ),
                        ]);
                        if (fields != null) {
                          setState(() {
                            splits.clear();
                            for (final e in fields.entries) {
                              if ((e.value as String).isNotEmpty) {
                                splits[e.key] = Money.parse(
                                  e.value as String,
                                  currency,
                                ).minor;
                              }
                            }
                          });
                        }
                      },
                      child: Text(context.tr('split')),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: busy || walletId == null || !validAmount
                    ? null
                    : () => save(),
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        context.tr(
                          date.isAfter(DateTime.now()) ? 'planned' : 'save',
                        ),
                      ),
              ),
            ],
          ),
  );
}

class ParserPage extends ConsumerStatefulWidget {
  const ParserPage({super.key});
  @override
  ConsumerState<ParserPage> createState() => _ParserPageState();
}

class _ParserPageState extends ConsumerState<ParserPage> {
  final input = TextEditingController();
  List<ParsedTransaction> parsed = [];
  final saved = <int>{};
  Map<String, String> categoryNames = {};
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageLayout(
    title: 'parser',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('reviewRequired'),
                style: const TextStyle(height: 1.6),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: input,
                minLines: 3,
                maxLines: 7,
                maxLength: 20000,
                decoration: InputDecoration(hintText: context.tr('parserHint')),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  final repo = ref.read(repositoryProvider),
                      engine = await ref
                          .read(repositoryProvider)
                          .categoryEngine();
                  categoryNames = {
                    for (final row in await repo.categories())
                      row['id'] as String: row['name'] as String,
                  };
                  final result = SmartParserEngine(categories: engine).parse(
                    input.text,
                    currency: await repo.baseCurrency(),
                    today: DateTime.now(),
                  );
                  setState(() {
                    parsed = result;
                    saved.clear();
                  });
                },
                icon: const MIcon('text', color: Colors.white, size: 20),
                label: Text(context.tr('parse')),
              ),
            ],
          ),
        ),
        if (parsed.isNotEmpty) const SectionTitle('review'),
        for (var i = 0; i < parsed.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parsed[i].title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Text(parsed[i].amount?.format() ?? context.tr('invalid')),
                  const SizedBox(height: 6),
                  Text(
                    '${parsed[i].date == null ? context.tr('invalid') : isoDay(parsed[i].date!)} · ${context.categoryText(categoryNames[parsed[i].category.categoryId] ?? parsed[i].category.categoryId ?? 'category')}',
                  ),
                  if (parsed[i].issues.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      '${context.tr('reviewRequired')}\n${parsed[i].issues.map((key) => context.tr('parse_$key')).join('\n')}',
                      style: const TextStyle(
                        color: MizonColors.warning,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: saved.contains(i)
                        ? null
                        : () async {
                            final entry = parsed[i];
                            // Every draft goes through the editable transaction form and explicit save.
                            final result = await context.push<bool>(
                              '/add',
                              extra: {
                                'kind': entry.kind,
                                'title': entry.title,
                                'date': entry.date == null
                                    ? null
                                    : isoDay(entry.date!),
                                'amountMinor': entry.amount?.minor,
                                'currency': entry.amount?.currency.code,
                                'categoryKey':
                                    CategoryEngine.words.containsKey(
                                      entry.category.categoryId,
                                    )
                                    ? entry.category.categoryId
                                    : null,
                                'categoryId':
                                    CategoryEngine.words.containsKey(
                                      entry.category.categoryId,
                                    )
                                    ? null
                                    : entry.category.categoryId,
                                'dateRequired': entry.date == null,
                              },
                            );
                            if (result == true && mounted) {
                              setState(() => saved.add(i));
                            }
                          },
                    child: Text(
                      context.tr(saved.contains(i) ? 'saved' : 'review'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class TransactionDetailPage extends ConsumerStatefulWidget {
  final String id;
  const TransactionDetailPage({super.key, required this.id});
  @override
  ConsumerState<TransactionDetailPage> createState() =>
      _TransactionDetailPageState();
}

class _TransactionDetailPageState extends ConsumerState<TransactionDetailPage> {
  Future<DbRow> load(MizonRepository repo) async {
    final tx = (await repo.db.rows(
      'SELECT * FROM transactions WHERE id=? AND profile_id=?',
      [widget.id, repo.scope],
    )).single;
    return {
      'tx': tx,
      'entries': await repo.db.rows(
        'SELECT e.*,a.name,a.kind FROM ledger_entries e JOIN accounts a ON a.id=e.account_id WHERE transaction_id=? AND e.profile_id=?',
        [widget.id, repo.scope],
      ),
      'attachments': await repo.db.rows(
        'SELECT * FROM attachments WHERE transaction_id=? AND profile_id=?',
        [widget.id, repo.scope],
      ),
      'items': await repo.db.rows(
        'SELECT * FROM receipt_items WHERE transaction_id=? AND profile_id=?',
        [widget.id, repo.scope],
      ),
      'versions': await repo.transactionHistory(widget.id),
      'audit': await repo.db.rows(
        'SELECT * FROM audit_logs WHERE entity_id=? AND profile_id=? ORDER BY created_at DESC',
        [widget.id, repo.scope],
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(changesProvider);
    final repo = ref.watch(repositoryProvider), files = LocalFileService(repo);
    return PageLayout(
      title: 'transactions',
      child: DataView(
        future: load(repo),
        retry: () => setState(() {}),
        builder: (data) {
          final tx = data['tx'] as DbRow,
              metadata = jsonDecode(tx['metadata_json'] as String) as DbRow;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx['title'] as String,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${context.tr(tx['kind'] as String)} · ${tx['local_date']} · ${context.tr(tx['status'] as String)}',
                    ),
                    if ((tx['note'] as String).isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(tx['note'] as String),
                    ],
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (metadata['walletId'] != null &&
                            [
                              'expense',
                              'income',
                              'transfer',
                              'saving',
                              'refund',
                              'adjustment',
                            ].contains(tx['kind'])) ...[
                          ActionChip(
                            label: Text(context.tr('edit')),
                            onPressed: tx['status'] != 'posted'
                                ? null
                                : () => context.push(
                                    '/add',
                                    extra: {
                                      ...metadata,
                                      'replacesId': widget.id,
                                    },
                                  ),
                          ),
                          ActionChip(
                            label: Text(context.tr('copy')),
                            onPressed: () => context.push(
                              '/add',
                              extra: {
                                ...metadata,
                                'date': isoDay(DateTime.now()),
                              },
                            ),
                          ),
                          ActionChip(
                            label: Text(context.tr('saveTemplate')),
                            onPressed: () => runAction(
                              context,
                              () => repo
                                  .addRecord('transaction_templates', {
                                    'name': tx['title'],
                                    'data_json': jsonEncode(metadata),
                                    'favorite': 1,
                                  })
                                  .then((_) {}),
                            ),
                          ),
                        ],
                        ActionChip(
                          label: Text(context.tr('favorite')),
                          avatar: MIcon(
                            'star',
                            size: 16,
                            color: tx['favorite'] == 1
                                ? MizonColors.warning
                                : null,
                          ),
                          onPressed: () => runAction(context, () async {
                            await repo.db.updateRow(
                              'transactions',
                              widget.id,
                              repo.scope,
                              {'favorite': tx['favorite'] == 1 ? 0 : 1},
                            );
                            repo.changed();
                          }),
                        ),
                        if (['posted', 'void'].contains(tx['status']))
                          ActionChip(
                            label: Text(
                              context.tr(
                                tx['status'] == 'void' ? 'restore' : 'cancel',
                              ),
                            ),
                            onPressed: () async {
                              if (await askConfirm(context, 'cancelConfirm') &&
                                  context.mounted) {
                                await runAction(
                                  context,
                                  () => repo.setTransactionStatus([
                                    widget.id,
                                  ], restore: tx['status'] == 'void'),
                                );
                              }
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if ((data['versions'] as List).length > 1) ...[
                const SectionTitle('versions'),
                Panel(
                  child: Column(
                    children: [
                      for (final version
                          in (data['versions'] as List).cast<DbRow>())
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(version['title'] as String),
                          subtitle: Text(
                            '${version['local_date']} · ${context.tr(version['status'] as String)}',
                          ),
                          trailing: version['id'] == widget.id
                              ? const MIcon('check', size: 18)
                              : const MIcon('chevron', size: 18),
                          onTap: version['id'] == widget.id
                              ? null
                              : () => context.push(
                                  '/transaction/${version['id']}',
                                ),
                        ),
                    ],
                  ),
                ),
              ],
              const SectionTitle('attachments'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => runAction(
                      context,
                      () => files.attach(widget.id, camera: true),
                    ),
                    icon: const MIcon('camera', size: 18),
                    label: Text(context.tr('camera')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        runAction(context, () => files.attach(widget.id)),
                    icon: const MIcon('file', size: 18),
                    label: Text(context.tr('file')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => runAction(context, () async {
                      final selected = await LocalFileService.pick([
                        'jpg',
                        'jpeg',
                        'png',
                      ]);
                      if (selected == null) return;
                      final text = await files.decodeQr(selected.$2);
                      if (!context.mounted) return;
                      await showDialog<void>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: Text(context.tr('qr')),
                          content: SelectableText(text),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c),
                              child: Text(context.tr('close')),
                            ),
                          ],
                        ),
                      );
                    }),
                    icon: const MIcon('search', size: 18),
                    label: Text(context.tr('qr')),
                  ),
                ],
              ),
              for (final attachment in data['attachments'] as List<DbRow>)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Panel(
                    child: Column(
                      children: [
                        if ((attachment['mime'] as String).startsWith('image/'))
                          DataView(
                            future: files.attachment(attachment),
                            builder: (bytes) => ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.memory(
                                bytes,
                                height: 200,
                                cacheHeight: 600,
                                fit: BoxFit.contain,
                                semanticLabel: attachment['filename'] as String,
                              ),
                            ),
                          ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(attachment['filename'] as String),
                          subtitle: Text(
                            '${number(attachment, 'size_bytes') ~/ 1024} KB',
                          ),
                          trailing: IconButton(
                            tooltip: context.tr('delete'),
                            onPressed: () async {
                              if (await askConfirm(context, 'delete') &&
                                  context.mounted) {
                                await runAction(
                                  context,
                                  () => files.removeAttachment(attachment),
                                );
                              }
                            },
                            icon: const MIcon('trash'),
                          ),
                          onTap: () => runAction(context, () async {
                            await LocalFileService.save(
                              attachment['filename'] as String,
                              await files.attachment(attachment),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              SectionTitle(
                'receiptItems',
                onTap: () async {
                  final fields = await recordForm(context, 'receiptItems', [
                    const FieldSpec('name', 'name'),
                    const FieldSpec(
                      'quantity',
                      'amount',
                      kind: 'number',
                      initial: '1',
                    ),
                    const FieldSpec('amount', 'amount', kind: 'money'),
                  ]);
                  if (fields == null) return;
                  final base = await repo.baseCurrency();
                  if (context.mounted) {
                    await runAction(
                      context,
                      () => repo
                          .addRecord('receipt_items', {
                            'transaction_id': widget.id,
                            'name': fields['name'],
                            'quantity_text': fields['quantity'],
                            'total_minor': Money.parse(
                              fields['amount'] as String,
                              base,
                            ).minor,
                          })
                          .then((_) {}),
                    );
                  }
                },
              ),
              Panel(
                child: Column(
                  children: [
                    for (final item in data['items'] as List<DbRow>)
                      ListTile(
                        title: Text(item['name'] as String),
                        subtitle: Text('× ${item['quantity_text']}'),
                        trailing: Text('${number(item, 'total_minor') ~/ 100}'),
                      ),
                    if ((data['items'] as List).isEmpty)
                      Text(context.tr('empty')),
                  ],
                ),
              ),
              const SectionTitle('history'),
              Panel(
                child: Column(
                  children: [
                    for (final event in data['audit'] as List<DbRow>)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const MIcon('history', size: 20),
                        title: Text(event['action'] as String),
                        subtitle: Text(
                          DateTime.fromMillisecondsSinceEpoch(
                            number(event, 'created_at'),
                          ).toLocal().toString(),
                        ),
                      ),
                    if (tx['replaces_id'] != null)
                      TextButton(
                        onPressed: () =>
                            context.push('/transaction/${tx['replaces_id']}'),
                        child: Text(context.tr('history')),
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
).hasMatch(text);
    final validFraction =
        parts.length == 1 ||
        (currency.decimals > 0 && parts.last.length <= currency.decimals);
    if (text.length > 18 || !validSyntax || !validFraction) return old;
    return next;
  }

  bool get validAmount {
    try {
      return Money.parse(amount, currency).minor > 0;
    } on FormatException {
      return false;
    } on RangeError {
      return false;
    }
  }
  String? walletId, categoryId, targetId, memberId;
  int fee = 0;
  int? received;
  DateTime date = DateTime.now();
  final splits = <String, int>{};
  final participants = <String, int>{};
  List<DbRow> wallets = [], categories = [], members = [];
  bool loading = true, busy = false, adjustDown = false;
  bool dateConfirmed = true, rememberCategory = false;
  @override
  void initState() {
    super.initState();
    final initial = widget.initial ?? {};
    dateConfirmed = initial['dateRequired'] != true;
    kind = initial['kind'] as String? ?? 'expense';
    adjustDown =
        kind == 'adjustment' && (initial['amountMinor'] as int? ?? 0) < 0;
    title.text = initial['title'] as String? ?? '';
    note.text = initial['note'] as String? ?? '';
    tags.text = (initial['tags'] as List? ?? []).join(', ');
    walletId = initial['walletId'] as String?;
    categoryId = initial['categoryId'] as String?;
    targetId = initial['targetWalletId'] as String?;
    memberId = initial['memberId'] as String?;
    date =
        DateTime.tryParse(initial['date'] as String? ?? '') ?? DateTime.now();
    if (initial['amountMinor'] is int) {
      amount = Money(initial['amountMinor'] as int, Currency.uzs).decimal;
    }
    if (initial['participants'] is Map) {
      participants.addAll(
        (initial['participants'] as Map).map(
          (k, v) => MapEntry(k as String, v as int),
        ),
      );
    }
    fee = initial['feeMinor'] as int? ?? 0;
    received = initial['receivedMinor'] as int?;
    if (initial['splits'] is Map) {
      splits.addAll(
        (initial['splits'] as Map).map(
          (k, v) => MapEntry(k as String, v as int),
        ),
      );
    }
    initialize();
  }

  Future<void> initialize() async {
    final repo = ref.read(repositoryProvider);
    await runAction(context, () async {
      wallets = await repo.wallets();
      categories = await repo.categories();
      members = await repo.records('profile_members');
      walletId ??= wallets.firstOrNull?['id'] as String?;
      if (categoryId != null) {
        categoryId =
            await repo.setting('category_merge.$categoryId') ?? categoryId;
      }
      if (widget.initial?['currency'] != null) {
        walletId =
            wallets
                    .where(
                      (w) => w['currency_code'] == widget.initial!['currency'],
                    )
                    .firstOrNull?['id']
                as String?;
      }
      if (widget.initial?['amountMinor'] is int) {
        amount = Money(
          (widget.initial!['amountMinor'] as int).abs(),
          currency,
        ).decimal;
      }
      if (categoryId == null && widget.initial?['categoryKey'] != null) {
        categoryId = await repo.categoryId(
          widget.initial!['categoryKey'] as String,
          type: kind == 'income' ? 'income' : 'expense',
        );
      }
    }, success: false);
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    title.dispose();
    note.dispose();
    tags.dispose();
    amountController.dispose();
    super.dispose();
  }

  Currency get currency => Currency(
    wallets.where((w) => w['id'] == walletId).firstOrNull?['currency_code']
            as String? ??
        widget.initial?['currency'] as String? ??
        'UZS',
    wallets.where((w) => w['id'] == walletId).firstOrNull?['currency_decimals']
            as int? ??
        2,
  );
  String walletLabel(String? id) =>
      wallets.where((w) => w['id'] == id).firstOrNull?['name'] as String? ??
      context.tr('wallet');
  Currency get targetCurrency {
    final row = wallets.where((w) => w['id'] == targetId).firstOrNull;
    return Currency(
      row?['currency_code'] as String? ?? currency.code,
      row?['currency_decimals'] as int? ?? currency.decimals,
    );
  }

  Future<void> save({
    bool duplicate = false,
    bool limitsApproved = false,
  }) async {
    if (walletId == null || !validAmount) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    final repo = ref.read(repositoryProvider);
    try {
      if (!dateConfirmed) {
        throw ArgumentError('Choose and confirm the transaction date');
      }
      final value = Money.parse(amount, currency).minor;
      final input = TransactionInput(
        kind: kind,
        title: title.text.trim().isEmpty
            ? context.categoryText(
                categories
                            .where((c) => c['id'] == categoryId)
                            .firstOrNull?['name']
                        as String? ??
                    kind,
              )
            : title.text.trim(),
        walletId: walletId!,
        categoryId: categoryId,
        amountMinor: adjustDown ? -value : value,
        date: date,
        targetWalletId: targetId,
        feeMinor: fee,
        receivedMinor: received,
        note: note.text.trim(),
        tags: tags.text
            .split(',')
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toList(),
        memberId: memberId,
        splits: splits,
        participants: participants,
        replacesId: widget.initial?['replacesId'] as String?,
      );
      if (!limitsApproved) {
        final warnings = await repo.memberLimitWarnings(input);
        if (warnings.isNotEmpty) {
          if (!mounted) return;
          if (!await askConfirm(
            context,
            'memberLimitWarning',
            detail: warnings
                .map(
                  (m) =>
                      '${m['name']}: ${Money(number(m, 'projected'), m['currency'] as Currency).format()} / ${Money(number(m, 'limit_minor'), m['currency'] as Currency).format()}',
                )
                .join('\n'),
          )) {
            return;
          }
          limitsApproved = true;
        }
      }
      if (!duplicate && await repo.possibleDuplicate(input)) {
        if (!mounted) return;
        if (await askConfirm(context, 'duplicate')) {
          if (mounted) {
            setState(() => busy = false);
            await save(duplicate: true, limitsApproved: limitsApproved);
          }
        }
        return;
      }
      if (date.isAfter(DateTime.now())) {
        if (!['income', 'expense'].contains(kind) || input.replacesId != null) {
          throw ArgumentError('Schedule an income or expense separately');
        }
        await repo.addRecord('recurring_rules', {
          'name': input.title,
          'frequency': 'daily',
          'interval': 1,
          'start_date': isoDay(date),
          'end_date': isoDay(date),
          'auto_post': 0,
          'data_json': jsonEncode(input.toJson()),
        });
      } else {
        await repo.saveTransaction(
          input,
          allowDuplicate: duplicate,
          rememberCategory: rememberCategory,
        );
      }
      if (mounted) context.pop(true);
    } on MissingRate catch (error) {
      if (!mounted) return;
      final fields = await recordForm(context, 'manualRate', [
        FieldSpec('rate', 'rate', kind: 'money', hint: 'manualRate'),
      ]);
      if (fields != null) {
        await repo.addRate(
          error.from,
          error.to,
          fields['rate'] as String,
          DateTime.parse(error.date),
        );
        if (mounted) {
          setState(() => busy = false);
          await save(duplicate: duplicate, limitsApproved: limitsApproved);
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error')}: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageLayout(
    title: 'quickAdd',
    actions: [
      IconButton(
        tooltip: context.tr('wallets'),
        icon: const MIcon('wallet'),
        onPressed: () async {
          await context.push('/module/wallets');
          if (mounted) await initialize();
        },
      ),
      TextButton.icon(
        onPressed: () => context.push('/parser'),
        icon: const MIcon('text', size: 18),
        label: Text(context.tr('parser')),
      ),
    ],
    child: loading
        ? const Center(child: CircularProgressIndicator())
        : wallets.isEmpty
        ? EmptyState(onAdd: () => context.push('/module/wallets'))
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final k in [
                    'expense',
                    'income',
                    'transfer',
                    'refund',
                    'adjustment',
                  ])
                    ChoiceChip(
                      label: Text(context.tr(k)),
                      selected: kind == k,
                      onSelected: (_) => setState(() {
                        kind = k;
                        categoryId = null;
                        splits.clear();
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Semantics(
                label: context.tr('amount'),
                value: '$amount ${currency.code}',
                child: Panel(
                  child: Column(
                    children: [
                      Text(
                        currency.code,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('transactionAmount'),
                        controller: amountController,
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: currency.decimals > 0,
                        ),
                        textInputAction: TextInputAction.done,
                        enabled: !busy,
                        inputFormatters: [
                          TextInputFormatter.withFunction((oldValue, newValue) {
                            final text = newValue.text;
                            final parts = text.split(RegExp(r'[.,]'));
                            if (text.length > 18 ||
                                !RegExp(r'^\d*(?:[.,]\d*)?$').hasMatch(text) ||
                                (parts.length > 1 &&
                                    (currency.decimals == 0 ||
                                        parts.last.length > currency.decimals))) {
                              return oldValue;
                            }
                            return newValue;
                          }),
                        ],
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: context.tr('amount'),
                          hintText: '0',
                          prefixText: adjustDown ? '−' : null,
                        ),
                        style: TextStyle(
                          fontSize: amount.length > 12 ? 28 : 44,
                          fontWeight: FontWeight.w700,
                          fontFeatures: moneyFeatures,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (kind == 'adjustment')
                        SwitchListTile.adaptive(
                          title: Text(context.tr('withdraw')),
                          value: adjustDown,
                          onChanged: (v) => setState(() => adjustDown = v),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Column(
                  children: [
                    ListTile(
                      leading: const MIcon(
                        'wallet',
                        color: MizonColors.primary,
                      ),
                      title: Text(walletLabel(walletId)),
                      subtitle: Text(context.tr('wallet')),
                      trailing: const MIcon('chevron', size: 18),
                      onTap: () async {
                        final chosen = await _pick(
                          context,
                          'wallet',
                          wallets,
                          label: (w) => '${w['name']} · ${w['currency_code']}',
                        );
                        if (chosen != null) {
                          setState(() {
                            final oldCode = currency.code;
                            walletId = chosen;
                            if (oldCode != currency.code) {
                              amount = '0';
                              fee = 0;
                              received = null;
                              splits.clear();
                              participants.clear();
                            }
                          });
                        }
                      },
                    ),
                    if (kind != 'transfer' && kind != 'adjustment')
                      ListTile(
                        leading: const MIcon(
                          'category',
                          color: MizonColors.primary,
                        ),
                        title: Text(
                          context.categoryText(
                            categories
                                        .where((c) => c['id'] == categoryId)
                                        .firstOrNull?['name']
                                    as String? ??
                                'category',
                          ),
                        ),
                        subtitle: splits.isEmpty
                            ? null
                            : Text('${splits.length} ${context.tr('split')}'),
                        trailing: const MIcon('chevron', size: 18),
                        onTap: () async {
                          final chosen = await _pick(
                            context,
                            'category',
                            categories
                                .where(
                                  (c) =>
                                      c['type'] ==
                                      (kind == 'income' ? 'income' : 'expense'),
                                )
                                .toList(),
                            label: (c) =>
                                context.categoryText(c['name'] as String),
                          );
                          if (chosen != null) {
                            setState(() => categoryId = chosen);
                          }
                        },
                      ),
                    if (kind == 'transfer') ...[
                      ListTile(
                        leading: const MIcon(
                          'transfer',
                          color: MizonColors.primary,
                        ),
                        title: Text(walletLabel(targetId)),
                        subtitle: Text(context.tr('destination')),
                        trailing: const MIcon('chevron', size: 18),
                        onTap: () async {
                          final chosen = await _pick(
                            context,
                            'destination',
                            wallets.where((w) => w['id'] != walletId).toList(),
                            label: (w) =>
                                '${w['name']} · ${w['currency_code']}',
                          );
                          if (chosen != null) setState(() => targetId = chosen);
                        },
                      ),
                      ListTile(
                        leading: const MIcon('currency'),
                        title: Text(context.tr('fee')),
                        subtitle: Text(Money(fee, currency).format()),
                        onTap: () async {
                          final fields = await recordForm(context, 'transfer', [
                            FieldSpec(
                              'fee',
                              'fee',
                              kind: 'money',
                              initial: Money(fee, currency).decimal,
                            ),
                            FieldSpec(
                              'received',
                              'received',
                              kind: 'money',
                              required: false,
                              initial: received == null
                                  ? ''
                                  : Money(received!, targetCurrency).decimal,
                            ),
                          ]);
                          if (fields != null) {
                            setState(() {
                              fee = Money.parse(
                                fields['fee'] as String,
                                currency,
                              ).minor;
                              received = (fields['received'] as String).isEmpty
                                  ? null
                                  : Money.parse(
                                      fields['received'] as String,
                                      targetCurrency,
                                    ).minor;
                            });
                          }
                        },
                      ),
                    ],
                    ListTile(
                      leading: const MIcon('calendar'),
                      title: Text(isoDay(date)),
                      subtitle: Text(context.tr('date')),
                      trailing: const MIcon('chevron', size: 18),
                      onTap: () async {
                        final day = await showDatePicker(
                          context: context,
                          initialDate: date,
                          firstDate: DateTime(1900),
                          lastDate: DateTime(2200),
                        );
                        if (day == null || !context.mounted) return;
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(date),
                        );
                        if (time != null) {
                          dateConfirmed = true;
                          setState(
                            () => date = DateTime(
                              day.year,
                              day.month,
                              day.day,
                              time.hour,
                              time.minute,
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: title,
                decoration: InputDecoration(labelText: context.tr('name')),
                maxLength: 500,
              ),
              const SizedBox(height: 8),
              ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                title: Text(context.tr('more')),
                children: [
                  TextField(
                    controller: note,
                    decoration: InputDecoration(labelText: context.tr('note')),
                    maxLines: 3,
                    maxLength: 2000,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tags,
                    decoration: InputDecoration(
                      labelText: context.tr('tags'),
                      hintText: context.tr('tagHint'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (members.isNotEmpty)
                    ListTile(
                      title: Text(context.tr('member')),
                      subtitle: Text(
                        members
                                    .where((m) => m['id'] == memberId)
                                    .firstOrNull?['name']
                                as String? ??
                            context.tr('all'),
                      ),
                      onTap: () async {
                        final chosen = await _pick(
                          context,
                          'member',
                          members,
                          label: (m) => m['name'] as String,
                        );
                        if (chosen != null) setState(() => memberId = chosen);
                      },
                    ),
                  if (members.isNotEmpty &&
                      ['expense', 'refund'].contains(kind))
                    OutlinedButton(
                      onPressed: () async {
                        final values =
                            await recordForm(context, 'splitPeople', [
                              for (final member in members)
                                FieldSpec(
                                  member['id'] as String,
                                  member['name'] as String,
                                  kind: 'money',
                                  required: false,
                                  initial: participants[member['id']] == null
                                      ? ''
                                      : Money(
                                          participants[member['id']]!,
                                          currency,
                                        ).decimal,
                                ),
                            ]);
                        if (values != null) {
                          setState(() {
                            participants.clear();
                            for (final item in values.entries) {
                              if ((item.value as String).isNotEmpty) {
                                participants[item.key] = Money.parse(
                                  item.value as String,
                                  currency,
                                ).minor;
                              }
                            }
                          });
                        }
                      },
                      child: Text(context.tr('splitPeople')),
                    ),
                  if (['expense', 'income', 'refund'].contains(kind))
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('rememberCategory')),
                      value: rememberCategory,
                      onChanged: (value) =>
                          setState(() => rememberCategory = value),
                    ),
                  if (kind == 'expense')
                    OutlinedButton(
                      onPressed: () async {
                        final expense = categories
                            .where((c) => c['type'] == 'expense')
                            .toList();
                        final fields = await recordForm(context, 'split', [
                          for (final category in expense)
                            FieldSpec(
                              category['id'] as String,
                              context.categoryText(category['name'] as String),
                              kind: 'money',
                              required: false,
                              initial: splits[category['id']] == null
                                  ? ''
                                  : Money(
                                      splits[category['id']]!,
                                      currency,
                                    ).decimal,
                            ),
                        ]);
                        if (fields != null) {
                          setState(() {
                            splits.clear();
                            for (final e in fields.entries) {
                              if ((e.value as String).isNotEmpty) {
                                splits[e.key] = Money.parse(
                                  e.value as String,
                                  currency,
                                ).minor;
                              }
                            }
                          });
                        }
                      },
                      child: Text(context.tr('split')),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: busy || walletId == null || !validAmount
                    ? null
                    : () => save(),
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        context.tr(
                          date.isAfter(DateTime.now()) ? 'planned' : 'save',
                        ),
                      ),
              ),
            ],
          ),
  );
}

class ParserPage extends ConsumerStatefulWidget {
  const ParserPage({super.key});
  @override
  ConsumerState<ParserPage> createState() => _ParserPageState();
}

class _ParserPageState extends ConsumerState<ParserPage> {
  final input = TextEditingController();
  List<ParsedTransaction> parsed = [];
  final saved = <int>{};
  Map<String, String> categoryNames = {};
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageLayout(
    title: 'parser',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('reviewRequired'),
                style: const TextStyle(height: 1.6),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: input,
                minLines: 3,
                maxLines: 7,
                maxLength: 20000,
                decoration: InputDecoration(hintText: context.tr('parserHint')),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  final repo = ref.read(repositoryProvider),
                      engine = await ref
                          .read(repositoryProvider)
                          .categoryEngine();
                  categoryNames = {
                    for (final row in await repo.categories())
                      row['id'] as String: row['name'] as String,
                  };
                  final result = SmartParserEngine(categories: engine).parse(
                    input.text,
                    currency: await repo.baseCurrency(),
                    today: DateTime.now(),
                  );
                  setState(() {
                    parsed = result;
                    saved.clear();
                  });
                },
                icon: const MIcon('text', color: Colors.white, size: 20),
                label: Text(context.tr('parse')),
              ),
            ],
          ),
        ),
        if (parsed.isNotEmpty) const SectionTitle('review'),
        for (var i = 0; i < parsed.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parsed[i].title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Text(parsed[i].amount?.format() ?? context.tr('invalid')),
                  const SizedBox(height: 6),
                  Text(
                    '${parsed[i].date == null ? context.tr('invalid') : isoDay(parsed[i].date!)} · ${context.categoryText(categoryNames[parsed[i].category.categoryId] ?? parsed[i].category.categoryId ?? 'category')}',
                  ),
                  if (parsed[i].issues.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      '${context.tr('reviewRequired')}\n${parsed[i].issues.map((key) => context.tr('parse_$key')).join('\n')}',
                      style: const TextStyle(
                        color: MizonColors.warning,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: saved.contains(i)
                        ? null
                        : () async {
                            final entry = parsed[i];
                            // Every draft goes through the editable transaction form and explicit save.
                            final result = await context.push<bool>(
                              '/add',
                              extra: {
                                'kind': entry.kind,
                                'title': entry.title,
                                'date': entry.date == null
                                    ? null
                                    : isoDay(entry.date!),
                                'amountMinor': entry.amount?.minor,
                                'currency': entry.amount?.currency.code,
                                'categoryKey':
                                    CategoryEngine.words.containsKey(
                                      entry.category.categoryId,
                                    )
                                    ? entry.category.categoryId
                                    : null,
                                'categoryId':
                                    CategoryEngine.words.containsKey(
                                      entry.category.categoryId,
                                    )
                                    ? null
                                    : entry.category.categoryId,
                                'dateRequired': entry.date == null,
                              },
                            );
                            if (result == true && mounted) {
                              setState(() => saved.add(i));
                            }
                          },
                    child: Text(
                      context.tr(saved.contains(i) ? 'saved' : 'review'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class TransactionDetailPage extends ConsumerStatefulWidget {
  final String id;
  const TransactionDetailPage({super.key, required this.id});
  @override
  ConsumerState<TransactionDetailPage> createState() =>
      _TransactionDetailPageState();
}

class _TransactionDetailPageState extends ConsumerState<TransactionDetailPage> {
  Future<DbRow> load(MizonRepository repo) async {
    final tx = (await repo.db.rows(
      'SELECT * FROM transactions WHERE id=? AND profile_id=?',
      [widget.id, repo.scope],
    )).single;
    return {
      'tx': tx,
      'entries': await repo.db.rows(
        'SELECT e.*,a.name,a.kind FROM ledger_entries e JOIN accounts a ON a.id=e.account_id WHERE transaction_id=? AND e.profile_id=?',
        [widget.id, repo.scope],
      ),
      'attachments': await repo.db.rows(
        'SELECT * FROM attachments WHERE transaction_id=? AND profile_id=?',
        [widget.id, repo.scope],
      ),
      'items': await repo.db.rows(
        'SELECT * FROM receipt_items WHERE transaction_id=? AND profile_id=?',
        [widget.id, repo.scope],
      ),
      'versions': await repo.transactionHistory(widget.id),
      'audit': await repo.db.rows(
        'SELECT * FROM audit_logs WHERE entity_id=? AND profile_id=? ORDER BY created_at DESC',
        [widget.id, repo.scope],
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(changesProvider);
    final repo = ref.watch(repositoryProvider), files = LocalFileService(repo);
    return PageLayout(
      title: 'transactions',
      child: DataView(
        future: load(repo),
        retry: () => setState(() {}),
        builder: (data) {
          final tx = data['tx'] as DbRow,
              metadata = jsonDecode(tx['metadata_json'] as String) as DbRow;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx['title'] as String,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${context.tr(tx['kind'] as String)} · ${tx['local_date']} · ${context.tr(tx['status'] as String)}',
                    ),
                    if ((tx['note'] as String).isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(tx['note'] as String),
                    ],
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (metadata['walletId'] != null &&
                            [
                              'expense',
                              'income',
                              'transfer',
                              'saving',
                              'refund',
                              'adjustment',
                            ].contains(tx['kind'])) ...[
                          ActionChip(
                            label: Text(context.tr('edit')),
                            onPressed: tx['status'] != 'posted'
                                ? null
                                : () => context.push(
                                    '/add',
                                    extra: {
                                      ...metadata,
                                      'replacesId': widget.id,
                                    },
                                  ),
                          ),
                          ActionChip(
                            label: Text(context.tr('copy')),
                            onPressed: () => context.push(
                              '/add',
                              extra: {
                                ...metadata,
                                'date': isoDay(DateTime.now()),
                              },
                            ),
                          ),
                          ActionChip(
                            label: Text(context.tr('saveTemplate')),
                            onPressed: () => runAction(
                              context,
                              () => repo
                                  .addRecord('transaction_templates', {
                                    'name': tx['title'],
                                    'data_json': jsonEncode(metadata),
                                    'favorite': 1,
                                  })
                                  .then((_) {}),
                            ),
                          ),
                        ],
                        ActionChip(
                          label: Text(context.tr('favorite')),
                          avatar: MIcon(
                            'star',
                            size: 16,
                            color: tx['favorite'] == 1
                                ? MizonColors.warning
                                : null,
                          ),
                          onPressed: () => runAction(context, () async {
                            await repo.db.updateRow(
                              'transactions',
                              widget.id,
                              repo.scope,
                              {'favorite': tx['favorite'] == 1 ? 0 : 1},
                            );
                            repo.changed();
                          }),
                        ),
                        if (['posted', 'void'].contains(tx['status']))
                          ActionChip(
                            label: Text(
                              context.tr(
                                tx['status'] == 'void' ? 'restore' : 'cancel',
                              ),
                            ),
                            onPressed: () async {
                              if (await askConfirm(context, 'cancelConfirm') &&
                                  context.mounted) {
                                await runAction(
                                  context,
                                  () => repo.setTransactionStatus([
                                    widget.id,
                                  ], restore: tx['status'] == 'void'),
                                );
                              }
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if ((data['versions'] as List).length > 1) ...[
                const SectionTitle('versions'),
                Panel(
                  child: Column(
                    children: [
                      for (final version
                          in (data['versions'] as List).cast<DbRow>())
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(version['title'] as String),
                          subtitle: Text(
                            '${version['local_date']} · ${context.tr(version['status'] as String)}',
                          ),
                          trailing: version['id'] == widget.id
                              ? const MIcon('check', size: 18)
                              : const MIcon('chevron', size: 18),
                          onTap: version['id'] == widget.id
                              ? null
                              : () => context.push(
                                  '/transaction/${version['id']}',
                                ),
                        ),
                    ],
                  ),
                ),
              ],
              const SectionTitle('attachments'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => runAction(
                      context,
                      () => files.attach(widget.id, camera: true),
                    ),
                    icon: const MIcon('camera', size: 18),
                    label: Text(context.tr('camera')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        runAction(context, () => files.attach(widget.id)),
                    icon: const MIcon('file', size: 18),
                    label: Text(context.tr('file')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => runAction(context, () async {
                      final selected = await LocalFileService.pick([
                        'jpg',
                        'jpeg',
                        'png',
                      ]);
                      if (selected == null) return;
                      final text = await files.decodeQr(selected.$2);
                      if (!context.mounted) return;
                      await showDialog<void>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: Text(context.tr('qr')),
                          content: SelectableText(text),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c),
                              child: Text(context.tr('close')),
                            ),
                          ],
                        ),
                      );
                    }),
                    icon: const MIcon('search', size: 18),
                    label: Text(context.tr('qr')),
                  ),
                ],
              ),
              for (final attachment in data['attachments'] as List<DbRow>)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Panel(
                    child: Column(
                      children: [
                        if ((attachment['mime'] as String).startsWith('image/'))
                          DataView(
                            future: files.attachment(attachment),
                            builder: (bytes) => ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.memory(
                                bytes,
                                height: 200,
                                cacheHeight: 600,
                                fit: BoxFit.contain,
                                semanticLabel: attachment['filename'] as String,
                              ),
                            ),
                          ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(attachment['filename'] as String),
                          subtitle: Text(
                            '${number(attachment, 'size_bytes') ~/ 1024} KB',
                          ),
                          trailing: IconButton(
                            tooltip: context.tr('delete'),
                            onPressed: () async {
                              if (await askConfirm(context, 'delete') &&
                                  context.mounted) {
                                await runAction(
                                  context,
                                  () => files.removeAttachment(attachment),
                                );
                              }
                            },
                            icon: const MIcon('trash'),
                          ),
                          onTap: () => runAction(context, () async {
                            await LocalFileService.save(
                              attachment['filename'] as String,
                              await files.attachment(attachment),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              SectionTitle(
                'receiptItems',
                onTap: () async {
                  final fields = await recordForm(context, 'receiptItems', [
                    const FieldSpec('name', 'name'),
                    const FieldSpec(
                      'quantity',
                      'amount',
                      kind: 'number',
                      initial: '1',
                    ),
                    const FieldSpec('amount', 'amount', kind: 'money'),
                  ]);
                  if (fields == null) return;
                  final base = await repo.baseCurrency();
                  if (context.mounted) {
                    await runAction(
                      context,
                      () => repo
                          .addRecord('receipt_items', {
                            'transaction_id': widget.id,
                            'name': fields['name'],
                            'quantity_text': fields['quantity'],
                            'total_minor': Money.parse(
                              fields['amount'] as String,
                              base,
                            ).minor,
                          })
                          .then((_) {}),
                    );
                  }
                },
              ),
              Panel(
                child: Column(
                  children: [
                    for (final item in data['items'] as List<DbRow>)
                      ListTile(
                        title: Text(item['name'] as String),
                        subtitle: Text('× ${item['quantity_text']}'),
                        trailing: Text('${number(item, 'total_minor') ~/ 100}'),
                      ),
                    if ((data['items'] as List).isEmpty)
                      Text(context.tr('empty')),
                  ],
                ),
              ),
              const SectionTitle('history'),
              Panel(
                child: Column(
                  children: [
                    for (final event in data['audit'] as List<DbRow>)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const MIcon('history', size: 20),
                        title: Text(event['action'] as String),
                        subtitle: Text(
                          DateTime.fromMillisecondsSinceEpoch(
                            number(event, 'created_at'),
                          ).toLocal().toString(),
                        ),
                      ),
                    if (tx['replaces_id'] != null)
                      TextButton(
                        onPressed: () =>
                            context.push('/transaction/${tx['replaces_id']}'),
                        child: Text(context.tr('history')),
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
