import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../database/repository.dart';
import '../security/security_service.dart';
import '../l10n/strings.dart';
import '../theme/design_system.dart';
import 'formats.dart';
export 'formats.dart';

class MIcon extends StatelessWidget {
  final String name;
  final Color? color;
  final double size;
  const MIcon(this.name, {super.key, this.color, this.size = 24});
  static const available = {
    'home',
    'transactions',
    'analytics',
    'menu',
    'add',
    'wallet',
    'arrowUp',
    'arrowDown',
    'transfer',
    'search',
    'filter',
    'calendar',
    'shield',
    'goal',
    'budget',
    'debt',
    'credit',
    'subscription',
    'profile',
    'report',
    'medal',
    'backup',
    'settings',
    'category',
    'repeat',
    'currency',
    'bell',
    'food',
    'transport',
    'health',
    'shopping',
    'education',
    'entertainment',
    'salary',
    'business',
    'gift',
    'other',
    'chevron',
    'eye',
    'close',
    'check',
    'text',
    'lock',
    'sun',
    'moon',
    'file',
    'camera',
    'history',
    'star',
    'edit',
    'trash',
    'dots',
  };
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/${available.contains(name) ? name : 'other'}.svg',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(
      color ?? Theme.of(context).colorScheme.onSurface,
      BlendMode.srcIn,
    ),
    excludeFromSemantics: true,
  );
}

class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 44});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * .26),
    child: SvgPicture.asset(
      'assets/brand/mizon-icon.svg',
      width: size,
      height: size,
      semanticsLabel: 'MIZON',
    ),
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(24),
    ),
    child: child,
  );
}

class PageLayout extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? bottom;
  final bool scroll;
  const PageLayout({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.bottom,
    this.scroll = true,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr(title)), actions: actions),
    bottomNavigationBar: bottom,
    body: SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: scroll
              ? SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  child: child,
                )
              : child,
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final VoidCallback? onTap;
  const SectionTitle(this.title, {super.key, this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            context.tr(title),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (onTap != null)
          TextButton(onPressed: onTap, child: Text(context.tr('viewAll'))),
      ],
    ),
  );
}

class AmountText extends StatelessWidget {
  final int minor;
  final Currency currency;
  final double size;
  final Color? color;
  final bool hidden;
  const AmountText(
    this.minor,
    this.currency, {
    super.key,
    this.size = 20,
    this.color,
    this.hidden = false,
  });
  @override
  Widget build(BuildContext context) => Text(
    hidden ? '••••••' : context.moneyLabel(Money(minor, currency)),
    style: TextStyle(
      fontFeatures: moneyFeatures,
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color,
    ),
    softWrap: true,
  );
}

class Metric extends StatelessWidget {
  final String title, icon;
  final int amount;
  final Currency currency;
  final Color color;
  const Metric({
    super.key,
    required this.title,
    required this.icon,
    required this.amount,
    required this.currency,
    required this.color,
  });
  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            MIcon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                context.tr(title),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AmountText(amount, currency, size: 16),
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  final VoidCallback? onAdd;
  final String icon, title, body;
  const EmptyState({
    super.key,
    this.onAdd,
    this.icon = 'wallet',
    this.title = 'empty',
    this.body = 'emptyBody',
  });
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Center(
            child: MIcon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 30,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          context.tr(title),
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(body),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        if (onAdd != null) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: Text(context.tr('add')),
          ),
        ],
      ],
    ),
  );
}

class DataView<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(T) builder;
  final VoidCallback? retry;
  const DataView({
    super.key,
    required this.future,
    required this.builder,
    this.retry,
  });
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.all(36),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (snapshot.hasError) {
        return Panel(
          child: Column(
            children: [
              Text(
                context.tr('error'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SelectableText(snapshot.error.toString()),
              if (retry != null)
                TextButton(onPressed: retry, child: Text(context.tr('retry'))),
            ],
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.all(36),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return builder(snapshot.data as T);
    },
  );
}

/// Full-device actions include profiles other than the currently unlocked one.
Future<DeviceDataGrant?> authorizeDeviceData(
  BuildContext context,
  MizonRepository repo,
) async {
  final profiles = await repo.db.rows(
        'SELECT id,name FROM profiles ORDER BY created_at',
      ),
      fields = <FieldSpec>[];
  for (final profile in profiles) {
    if (await repo.security.hasPin(profile['id'] as String)) {
      fields.add(
        FieldSpec(
          profile['id'] as String,
          profile['name'] as String,
          kind: 'password',
          hint: 'pinHint',
        ),
      );
    }
  }
  if (!context.mounted) return null;
  final pins = fields.isEmpty
      ? <String, dynamic>{}
      : await recordForm(context, 'allProfilesAuthorization', fields);
  if (pins == null) return null;
  return repo.security.authorizeDeviceData(
    profiles.map((p) => p['id'] as String).toList(),
    pins.map((k, v) => MapEntry(k, v as String)),
  );
}

Future<bool> askConfirm(
  BuildContext context,
  String message, {
  String? detail,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(context.tr('confirm')),
        content: Text(
          '${context.tr(message)}${detail == null ? '' : '\n\n$detail'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(context.tr('confirm')),
          ),
        ],
      ),
    ) ??
    false;

Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  bool success = true,
}) async {
  try {
    await action();
    if (context.mounted && success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('saved'))));
    }
    return true;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${context.tr('error')}: $error'),
          duration: const Duration(seconds: 6),
        ),
      );
    }
    return false;
  }
}

class FieldSpec {
  final String key, label;
  final String kind;
  final Object? initial;
  final bool required;
  final Map<String, String>? options;
  final String? hint;
  const FieldSpec(
    this.key,
    this.label, {
    this.kind = 'text',
    this.initial,
    this.required = true,
    this.options,
    this.hint,
  });
}

Future<DbRow?> recordForm(
  BuildContext context,
  String title,
  List<FieldSpec> fields,
) => showModalBottomSheet<DbRow>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (c) => _RecordForm(title: title, fields: fields),
);

class _RecordForm extends StatefulWidget {
  final String title;
  final List<FieldSpec> fields;
  const _RecordForm({required this.title, required this.fields});
  @override
  State<_RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<_RecordForm> {
  final form = GlobalKey<FormState>();
  final controllers = <String, TextEditingController>{};
  final values = <String, dynamic>{};
  @override
  void initState() {
    super.initState();
    for (final f in widget.fields) {
      if (f.kind == 'bool') {
        values[f.key] = f.initial == true || f.initial == 1;
      } else if (f.options != null) {
        values[f.key] =
            f.initial ?? (f.required ? f.options!.keys.firstOrNull : null);
      } else {
        controllers[f.key] = TextEditingController(
          text: f.initial?.toString() ?? '',
        );
      }
    }
  }

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 20,
    ),
    child: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(widget.title),
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            for (final field in widget.fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: field.kind == 'bool'
                    ? SwitchListTile.adaptive(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        title: Text(context.tr(field.label)),
                        value: values[field.key] as bool,
                        onChanged: (value) =>
                            setState(() => values[field.key] = value),
                      )
                    : field.options != null
                    ? DropdownButtonFormField<String>(
                        initialValue: values[field.key] as String?,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: context.tr(field.label),
                        ),
                        items: field.options!.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(
                                  e.value,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => values[field.key] = value,
                        validator: (v) => field.required && v == null
                            ? context.tr('required')
                            : null,
                      )
                    : TextFormField(
                        controller: controllers[field.key],
                        readOnly: field.kind == 'date',
                        obscureText: field.kind == 'password',
                        autocorrect: field.kind != 'password',
                        enableSuggestions: field.kind != 'password',
                        maxLines: field.kind == 'note' ? 3 : 1,
                        maxLength: field.kind == 'note'
                            ? 2000
                            : field.kind == 'text'
                            ? 500
                            : null,
                        keyboardType: ['money', 'number'].contains(field.kind)
                            ? const TextInputType.numberWithOptions(
                                decimal: true,
                              )
                            : TextInputType.text,
                        decoration: InputDecoration(
                          labelText: context.tr(field.label),
                          hintText: field.hint == null
                              ? null
                              : context.tr(field.hint!),
                          counterText: '',
                          suffixIcon: field.kind == 'date'
                              ? const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 18,
                                )
                              : null,
                        ),
                        onTap: field.kind == 'date'
                            ? () async {
                                final chosen = await showDatePicker(
                                  context: context,
                                  initialDate:
                                      DateTime.tryParse(
                                        controllers[field.key]!.text,
                                      ) ??
                                      DateTime.now(),
                                  firstDate: DateTime(1900),
                                  lastDate: DateTime(2200),
                                );
                                if (chosen != null) {
                                  controllers[field.key]!.text = isoDay(chosen);
                                }
                              }
                            : null,
                        validator: (value) {
                          if (field.required &&
                              (value == null || value.trim().isEmpty)) {
                            return context.tr('required');
                          }
                          if (value != null &&
                              value.isNotEmpty &&
                              field.kind == 'number' &&
                              int.tryParse(value) == null) {
                            return context.tr('invalid');
                          }
                          return null;
                        },
                      ),
              ),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(context, <String, dynamic>{
                    ...values,
                    ...controllers.map((k, c) => MapEntry(k, c.text.trim())),
                  });
                }
              },
              child: Text(context.tr('confirm')),
            ),
          ],
        ),
      ),
    ),
  );
}

class TransactionTile extends StatelessWidget {
  final DbRow row;
  final VoidCallback onTap;
  final bool selected, selecting;
  final ValueChanged<bool>? onSelected;
  const TransactionTile({
    super.key,
    required this.row,
    required this.onTap,
    this.selected = false,
    this.selecting = false,
    this.onSelected,
  });
  @override
  Widget build(BuildContext context) {
    final kind = row['kind'] as String;
    final income = ['income', 'refund'].contains(kind),
        expense = kind == 'expense';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = income
        ? (dark ? const Color(0xff4ade80) : MizonColors.income)
        : expense
        ? (dark ? const Color(0xfff87171) : MizonColors.expense)
        : Theme.of(context).colorScheme.primary;
    final code = row['currency_code'] as String? ?? 'UZS';
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      onLongPress: onSelected == null ? null : () => onSelected!(!selected),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            if (selecting)
              Checkbox(
                value: selected,
                onChanged: (v) => onSelected?.call(v ?? false),
              )
            else
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: MIcon(
                    row['category_name'] as String? ??
                        (income
                            ? 'arrowDown'
                            : expense
                            ? 'arrowUp'
                            : 'transfer'),
                    color: color,
                    size: 22,
                  ),
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row['title'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${context.categoryText(row['category_name'] as String? ?? kind)} · ${context.dateLabel(row['local_date'] as String)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${income
                    ? '+'
                    : expense
                    ? '−'
                    : ''}${context.moneyLabel(Money(number(row, 'amount_minor'), Currency(code, row['currency_decimals'] as int? ?? 2)))}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFeatures: moneyFeatures,
                  fontWeight: FontWeight.w600,
                  color: color,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
