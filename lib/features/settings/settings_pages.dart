import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../core/database/repository.dart';
import '../../core/database/schema.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/design_system.dart';
import '../../core/widgets/components.dart';

class SettingsPage extends ConsumerStatefulWidget {
  final String section;
  const SettingsPage({super.key, required this.section});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  MizonRepository get repo => ref.read(repositoryProvider);
  Future<DbRow> load() async {
    final settings = await repo.db.rows(
      'SELECT * FROM settings WHERE scope IN (?,?)',
      [repo.profileId ?? 'app', 'app'],
    );
    return {
      'settings': {
        for (final row in settings)
          '${row['scope']}.${row['key']}': row['value'],
      },
      'pin': repo.profileId != null && await repo.security.hasPin(repo.scope),
      'profile': repo.profileId == null ? null : await repo.profile(),
    };
  }

  Future<void> pinChange({bool remove = false}) async {
    final hasPin = await repo.security.hasPin(repo.scope);
    if (!mounted) return;
    final fields = await recordForm(context, 'pin', [
      if (hasPin) const FieldSpec('old', 'pin', kind: 'password'),
      if (!remove) ...[
        const FieldSpec('new', 'pin', kind: 'password', hint: 'pinHint'),
        const FieldSpec('confirm', 'confirm', kind: 'password'),
      ],
    ]);
    if (fields == null) return;
    if (hasPin &&
        !await repo.security.verifyPin(repo.scope, fields['old'] as String)) {
      await repo.audit('security', repo.scope, 'pin_change_denied');
      throw StateError('Invalid PIN');
    }
    if (remove) {
      await repo.security.removePin(repo.scope);
      await repo.setSetting('biometrics', 'false');
      await repo.audit('security', repo.scope, 'pin_removed');
    } else {
      if (fields['new'] != fields['confirm']) {
        throw ArgumentError('PIN values do not match');
      }
      await repo.security.setPin(repo.scope, fields['new'] as String);
      await repo.audit('security', repo.scope, 'pin_enabled');
    }
    repo.changed();
  }

  Future<void> choose(
    String title,
    String key,
    Map<String, String> choices, {
    String? current,
    String scope = 'app',
    ValueChanged<String>? onChanged,
  }) async {
    final selected = await recordForm(context, title, [
      FieldSpec('value', title, options: choices, initial: current),
    ]);
    if (selected != null) {
      await repo.setSetting(key, selected['value'] as String, scope: scope);
      onChanged?.call(selected['value'] as String);
      if (scope == 'app') {
        ref.read(formatPreferencesProvider.notifier).state = {
          ...ref.read(formatPreferencesProvider),
          key: selected['value'] as String,
        };
      }
    }
  }

  Future<void> erase() async {
    final fields = await recordForm(context, 'erase', [
      const FieldSpec('confirm', 'eraseConfirm'),
    ]);
    if (fields == null || fields['confirm'] != 'MIZON') return;
    if (!mounted) return;
    final grant = await authorizeDeviceData(context, repo);
    if (grant == null) return;
    if (!mounted || !await askConfirm(context, 'eraseConfirm')) return;
    await repo.security.requireDeviceDataAccess(
      (await repo.db.rows(
        'SELECT id FROM profiles',
      )).map((p) => p['id'] as String).toList(),
      grant,
    );
    await repo.db.run('PRAGMA foreign_keys=OFF');
    try {
      await repo.db.transaction(() async {
        for (final trigger in await repo.db.rows(
          "SELECT name FROM sqlite_master WHERE type='trigger'",
        )) {
          await repo.db.run('DROP TRIGGER ${trigger['name']}');
        }
        for (final table in await repo.db.rows(
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
        )) {
          await repo.db.run('DROP TABLE ${table['name']}');
        }
        for (final version in schemaMigrations.keys) {
          for (final sql in schemaMigrations[version]!) {
            await repo.db.run(sql);
          }
        }
      });
    } finally {
      await repo.db.run('PRAGMA foreign_keys=ON');
    }
    await repo.db.run('PRAGMA wal_checkpoint(TRUNCATE)');
    await repo.db.run('VACUUM');
    for (final folder in ['attachments', 'backups']) {
      final dir = Directory('${repo.directory.path}/$folder');
      if (await dir.exists()) await dir.delete(recursive: true);
    }
    for (final key in (await repo.security.storage.readAll()).keys) {
      if (key != 'mizon.master.v1') {
        await repo.security.storage.delete(key: key);
      }
    }
    repo.profileId = null;
    await repo.initialize();
    repo.changed();
    ref.read(lockedProvider.notifier).state = false;
    if (mounted) context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(changesProvider);
    if (['help', 'privacy', 'about'].contains(widget.section)) {
      return textPage();
    }
    return PageLayout(
      title: widget.section,
      child: DataView(
        future: load(),
        retry: () => setState(() {}),
        builder: (data) {
          final settings = data['settings'] as Map<String, dynamic>;
          String? setting(String key, {bool profile = false}) =>
              settings['${profile ? repo.scope : 'app'}.$key'] as String?;
          final hasPin = data['pin'] == true;
          if (widget.section == 'security') {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Panel(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const MIcon(
                          'lock',
                          color: MizonColors.primary,
                        ),
                        title: Text(context.tr('pin')),
                        subtitle: Text(
                          context.tr(hasPin ? 'active' : 'paused'),
                        ),
                        onTap: () => runAction(context, pinChange),
                      ),
                      if (hasPin)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const MIcon('trash'),
                          title: Text(
                            '${context.tr('delete')} ${context.tr('pin')}',
                          ),
                          onTap: () =>
                              runAction(context, () => pinChange(remove: true)),
                        ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr('biometrics')),
                        value: setting('biometrics', profile: true) == 'true',
                        onChanged: hasPin
                            ? (value) => runAction(context, () async {
                                if (value &&
                                    !await repo.security.authenticate(
                                      'MIZON',
                                    )) {
                                  throw StateError(
                                    'Biometric authentication is not available',
                                  );
                                }
                                await repo.setSetting(
                                  'biometrics',
                                  value.toString(),
                                );
                                await repo.audit(
                                  'security',
                                  repo.scope,
                                  value
                                      ? 'biometrics_enabled'
                                      : 'biometrics_disabled',
                                );
                              })
                            : null,
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr('autoLock')),
                        subtitle: Text(setting('auto_lock') ?? '30'),
                        onTap: () => runAction(context, () async {
                          final fields = await recordForm(context, 'autoLock', [
                            FieldSpec(
                              'seconds',
                              'autoLock',
                              kind: 'number',
                              initial: setting('auto_lock') ?? '30',
                            ),
                          ]);
                          if (fields == null) return;
                          final seconds = int.parse(
                            fields['seconds'] as String,
                          );
                          if (seconds < 0 || seconds > 3600) {
                            throw ArgumentError('0–3600 seconds');
                          }
                          await repo.setSetting(
                            'auto_lock',
                            '$seconds',
                            scope: 'app',
                          );
                        }),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr('screenshot')),
                        value: setting('screenshot') == 'true',
                        onChanged: (value) => runAction(context, () async {
                          await repo.security.protectScreen(value);
                          await repo.setSetting(
                            'screenshot',
                            value.toString(),
                            scope: 'app',
                          );
                        }),
                      ),
                      FilledButton.icon(
                        onPressed: hasPin
                            ? () =>
                                  ref.read(lockedProvider.notifier).state = true
                            : null,
                        icon: const MIcon(
                          'lock',
                          color: Colors.white,
                          size: 18,
                        ),
                        label: Text(context.tr('lockNow')),
                      ),
                    ],
                  ),
                ),
                const SectionTitle('history'),
                DataView(
                  future: repo.db.rows(
                    "SELECT * FROM audit_logs WHERE profile_id=? AND entity_type='security' ORDER BY created_at DESC LIMIT 50",
                    [repo.scope],
                  ),
                  builder: (events) => Panel(
                    child: Column(
                      children: [
                        if (events.isEmpty) Text(context.tr('empty')),
                        for (final event in events)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const MIcon('shield', size: 20),
                            title: Text(event['action'] as String),
                            subtitle: Text(
                              DateTime.fromMillisecondsSinceEpoch(
                                number(event, 'created_at'),
                              ).toString(),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionTitle('settings'),
              Panel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const MIcon('text'),
                      title: Text(context.tr('language')),
                      subtitle: Text(ref.watch(localeProvider)),
                      onTap: () => choose(
                        'language',
                        'language',
                        {
                          'uz': 'O‘zbekcha',
                          'uz_Cyrl': 'Ўзбекча',
                          'ru': 'Русский',
                          'en': 'English',
                        },
                        current: ref.read(localeProvider),
                        onChanged: (v) =>
                            ref.read(localeProvider.notifier).state = v,
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: MIcon(
                        ref.watch(themeProvider) == 'dark' ? 'moon' : 'sun',
                      ),
                      title: Text(context.tr('theme')),
                      subtitle: Text(context.tr(ref.watch(themeProvider))),
                      onTap: () => choose(
                        'theme',
                        'theme',
                        {
                          for (final key in ['light', 'dark', 'system'])
                            key: context.tr(key),
                        },
                        current: ref.read(themeProvider),
                        onChanged: (v) =>
                            ref.read(themeProvider.notifier).state = v,
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('reduceMotion')),
                      value: ref.watch(reduceMotionProvider),
                      onChanged: (v) {
                        ref.read(reduceMotionProvider.notifier).state = v;
                        repo.setSetting(
                          'reduce_motion',
                          v.toString(),
                          scope: 'app',
                        );
                      },
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('hideBalance')),
                      value: ref.watch(hiddenBalanceProvider),
                      onChanged: (v) {
                        ref.read(hiddenBalanceProvider.notifier).state = v;
                        repo.setSetting(
                          'hide_balance',
                          v.toString(),
                          scope: 'app',
                        );
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('dateFormat')),
                      subtitle: Text(setting('date_format') ?? 'YYYY-MM-DD'),
                      onTap: () => choose(
                        'dateFormat',
                        'date_format',
                        {
                          'YYYY-MM-DD': 'YYYY-MM-DD',
                          'DD.MM.YYYY': 'DD.MM.YYYY',
                          'MM/DD/YYYY': 'MM/DD/YYYY',
                        },
                        current: setting('date_format') ?? 'YYYY-MM-DD',
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('numberFormat')),
                      subtitle: Text(setting('number_format') ?? '1 234.56'),
                      onTap: () => choose(
                        'numberFormat',
                        'number_format',
                        {
                          '1 234.56': '1 234.56',
                          '1.234,56': '1.234,56',
                          '1,234.56': '1,234.56',
                        },
                        current: setting('number_format') ?? '1 234.56',
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('weekStart')),
                      subtitle: Text(
                        context.tr(setting('week_start') ?? 'monday'),
                      ),
                      onTap: () => choose(
                        'weekStart',
                        'week_start',
                        {
                          'monday': context.tr('monday'),
                          'sunday': context.tr('sunday'),
                        },
                        current: setting('week_start') ?? 'monday',
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('financialDay')),
                      subtitle: Text(setting('financial_day') ?? '1'),
                      onTap: () => runAction(context, () async {
                        final fields =
                            await recordForm(context, 'financialDay', [
                              FieldSpec(
                                'day',
                                'financialDay',
                                kind: 'number',
                                initial: setting('financial_day') ?? '1',
                              ),
                            ]);
                        if (fields == null) return;
                        final day = int.parse(fields['day'] as String);
                        if (day < 1 || day > 28) throw ArgumentError('1–28');
                        await repo.setSetting(
                          'financial_day',
                          '$day',
                          scope: 'app',
                        );
                      }),
                    ),
                    if (data['profile'] != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr('baseCurrency')),
                        subtitle: Text(
                          (data['profile'] as DbRow)['base_currency'] as String,
                        ),
                        trailing: const MIcon('currency'),
                        onTap: () => context.push('/module/currencies'),
                      ),
                  ],
                ),
              ),
              const SectionTitle('dashboardSettings'),
              Panel(
                child: Column(
                  children: [
                    for (final key in [
                      'wallets',
                      'cashflow',
                      'budgets',
                      'savings',
                      'upcoming',
                      'debts',
                      'financialHealth',
                    ])
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr(key)),
                        value:
                            setting('dashboard_widgets', profile: true) ==
                                null ||
                            (jsonDecode(
                                      setting(
                                        'dashboard_widgets',
                                        profile: true,
                                      )!,
                                    )
                                    as List)
                                .contains(key),
                        onChanged: (value) async {
                          final current =
                              setting('dashboard_widgets', profile: true) ==
                                  null
                              ? [
                                  'wallets',
                                  'cashflow',
                                  'budgets',
                                  'savings',
                                  'upcoming',
                                  'debts',
                                  'financialHealth',
                                ]
                              : (jsonDecode(
                                          setting(
                                            'dashboard_widgets',
                                            profile: true,
                                          )!,
                                        )
                                        as List)
                                    .cast<String>();
                          if (value && !current.contains(key)) current.add(key);
                          if (!value) current.remove(key);
                          await repo.setSetting(
                            'dashboard_widgets',
                            jsonEncode(current),
                          );
                        },
                      ),
                  ],
                ),
              ),
              const SectionTitle('notifications'),
              Panel(
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('notifications')),
                      value: setting('notifications', profile: true) == 'true',
                      onChanged: (value) => runAction(context, () async {
                        if (value &&
                            !await ref
                                .read(notificationProvider)
                                .requestPermission()) {
                          throw StateError(
                            'Notification permission was not granted',
                          );
                        }
                        await repo.setSetting(
                          'notifications',
                          value.toString(),
                        );
                        await ref.read(notificationProvider).reconcile(repo);
                      }),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('notificationDetails')),
                      value:
                          setting('notification_details', profile: true) ==
                          'true',
                      onChanged: (value) async {
                        await repo.setSetting(
                          'notification_details',
                          value.toString(),
                        );
                        await ref.read(notificationProvider).reconcile(repo);
                      },
                    ),
                    for (final item in [
                      ('daily_reminder', 'daily'),
                      ('weekly_reminder', 'weekly'),
                      ('monthly_reminder', 'monthly'),
                      ('notify_budgets', 'budgets'),
                      ('notify_debts', 'debts'),
                      ('notify_credits', 'credits'),
                      ('notify_subscriptions', 'subscriptions'),
                      ('notify_savings', 'savings'),
                    ])
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr(item.$2)),
                        value: item.$1.startsWith('notify_')
                            ? setting(item.$1, profile: true) != 'false'
                            : setting(item.$1, profile: true) == 'true',
                        onChanged: (value) => runAction(context, () async {
                          await repo.setSetting(item.$1, value.toString());
                          await ref.read(notificationProvider).reconcile(repo);
                        }),
                      ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('reminders')),
                      trailing: const MIcon('chevron', size: 18),
                      onTap: () => context.push('/module/reminders'),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('gamification')),
                      value: setting('gamification', profile: true) != 'false',
                      onChanged: (value) =>
                          repo.setSetting('gamification', value.toString()),
                    ),
                  ],
                ),
              ),
              const SectionTitle('backup'),
              Panel(
                child: Column(
                  children: [
                    for (final item in [
                      ('security', 'shield'),
                      ('backup', 'backup'),
                      ('privacy', 'shield'),
                      ('help', 'file'),
                      ('about', 'profile'),
                    ])
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: MIcon(item.$2),
                        title: Text(context.tr(item.$1)),
                        trailing: const MIcon('chevron', size: 18),
                        onTap: () => context.push('/module/${item.$1}'),
                      ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const MIcon('history'),
                      title: Text(context.tr('clear')),
                      subtitle: Text(context.tr('search')),
                      onTap: () => runAction(context, () async {
                        await repo.db.run(
                          'DELETE FROM search_history WHERE profile_id=?',
                          [repo.scope],
                        );
                        repo.changed();
                      }),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const MIcon('analytics'),
                      title: Text(context.tr('reconcile')),
                      onTap: () => runAction(context, () async {
                        await repo.db.integrity();
                        await repo.rebuildSummaries();
                      }),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const MIcon('trash', color: MizonColors.expense),
                      title: Text(
                        context.tr('erase'),
                        style: const TextStyle(color: MizonColors.expense),
                      ),
                      onTap: () => runAction(context, erase),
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

  Widget textPage() {
    final language = ref.watch(localeProvider);
    final texts = switch (widget.section) {
      'privacy' => [
        'MIZON ma’lumotlarni faqat qurilmangizda saqlaydi. Ilova internet, reklama, analitika, bank, SMS va tashqi AI xizmatlaridan foydalanmaydi.\n\nBaza SQLCipher orqali, ilovaga biriktirilgan fayllar AES-GCM orqali shifrlanadi. Kalitlar qurilmaning xavfsiz saqlash tizimida himoyalanadi. Qurilma buzib ochilgan bo‘lsa, operatsion tizim himoyasi cheklanishi mumkin.\n\nBackup faqat siz tanlagan faylga yoki ilovaning lokal backup papkasiga yoziladi. Faylni boshqa qurilmaga o‘zingiz ko‘chirishingiz mumkin. Backup parolini unutsangiz, uni tiklab beruvchi server yo‘q.\n\nAndroid’da ekran tasvirini cheklash mumkin. iOS ekran tasvirini butunlay taqiqlash imkonini bermaydi; fon ko‘rinishi berkitiladi.\n\nMa’lumotlarni Sozlamalar → Barcha ma’lumotlarni o‘chirish orqali o‘chirishingiz mumkin.',
        'MIZON хранит данные только на устройстве. Нет интернета, рекламы, телеметрии, банковских подключений, чтения SMS и внешних AI-сервисов.\n\nБаза шифруется SQLCipher, вложения — AES-GCM. Ключи защищаются хранилищем ОС. Копии создаются только локально или в выбранный вами файл. Передача между устройствами выполняется вручную. Восстановление забытого пароля сервером невозможно.\n\nAndroid поддерживает ограничение снимков экрана. iOS не позволяет полностью запретить их; превью в фоне скрывается. Данные можно удалить в настройках.',
        'MIZON keeps data on your device. It uses no internet access, ads, telemetry, bank connections, SMS reading or external AI services.\n\nSQLCipher encrypts the database; AES-GCM encrypts attachments. The OS secure store protects keys. Rooted or compromised devices can weaken OS protections.\n\nBackups are created in local app storage or a file you select. Transfer them manually. There is no server to recover a forgotten backup password.\n\nAndroid supports screenshot protection. iOS cannot prevent all screenshots; background previews are obscured. Erase local data through Settings.',
      ],
      'about' => [
        'MIZON 1.0.0\nSysOne\nYour Money. Your Control.\n\nTo‘liq offline shaxsiy moliya boshqaruvi. Hisoblar qo‘lda kiritilgan ma’lumotlarga asoslanadi. Kredit jadvali hisoblash modeli bo‘lib, bank shartnomasini almashtirmaydi.',
        'MIZON 1.0.0\nSysOne\nYour Money. Your Control.\n\nПолностью локальное управление финансами. Расчёты основаны на введённых вами данных. Кредитный график является моделью, а не банковским договором.',
        'MIZON 1.0.0\nSysOne\nYour Money. Your Control.\n\nOffline personal finance. Calculations use your recorded data. Loan schedules are mathematical models and do not replace a lender contract.',
      ],
      _ => [
        '1. Profil va hamyon yarating. Boshlang‘ich balans daromad hisoblanmaydi.\n\n2. Markaziy + orqali xarajat, daromad yoki o‘tkazma kiriting. Matndan kiritish yozuvlarni ajratadi; har birini tekshirib saqlang.\n\n3. Hamyonlar orasidagi o‘tkazma va jamg‘armaga o‘tkazish xarajat emas. Komissiya alohida xarajat.\n\n4. Qarz va kredit asosiy summalari daromad yoki xarajatga qo‘shilmaydi. Foizlar alohida hisoblanadi.\n\n5. Valyuta kurslarini qo‘lda kiriting. Tranzaksiya saqlanganda kurs yozib qolinadi.\n\n6. Rejalashtirilgan operatsiyalar balansni o‘zgartirmaydi. Takroriy yozuvlarni qo‘lda yoki oldindan tanlangan avtomatik rejimda tasdiqlang.\n\n7. Muhim o‘zgarishlardan oldin parolli backup yarating. Boshqa qurilmaga ko‘chirish uchun backup fayli va parolingiz kerak.\n\n8. Profil PIN-kodini va biometrik himoyani Xavfsizlik bo‘limida sozlang. Har bir profil alohida saqlanadi.',
        '1. Создайте профиль и кошелёк. Начальный баланс не является доходом.\n\n2. Нажмите + для операции. Ввод из текста требует проверки каждой записи.\n\n3. Переводы и накопления не являются расходами; комиссия учитывается отдельно.\n\n4. Основная сумма долгов не входит в доходы и расходы. Проценты учитываются отдельно.\n\n5. Вводите курсы вручную. Исторический курс сохраняется с операцией.\n\n6. Плановые записи не меняют баланс до подтверждения.\n\n7. Создавайте защищённые копии; для переноса нужны файл и пароль.\n\n8. Настройте PIN и биометрию для каждого профиля.',
        '1. Create a profile and wallet. Opening balance is not income.\n\n2. Use + to record an expense, income or transfer. Text parsing requires you to review every draft.\n\n3. Wallet transfers and savings contributions are not expenses. Fees are separate expenses.\n\n4. Debt principal is not income or expense. Interest is separate.\n\n5. Enter exchange rates manually. A historical rate is stored with each transaction.\n\n6. Planned occurrences do not affect balances before confirmation.\n\n7. Create password-protected backups. Manual device transfer needs the file and password.\n\n8. Set a PIN and biometrics for each local profile.',
      ],
    };
    final text = language == 'ru'
        ? texts[1]
        : language == 'en'
        ? texts[2]
        : language == 'uz_Cyrl'
        ? uzCyrillic(texts[0])
        : texts[0];
    return PageLayout(
      title: widget.section,
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BrandMark(size: 54),
            const SizedBox(height: 24),
            SelectableText(
              text,
              style: const TextStyle(fontSize: 15, height: 1.8),
            ),
            if (widget.section == 'about') ...[
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: 'MIZON',
                  applicationVersion: '1.0.0',
                  applicationLegalese: '© 2026 SysOne',
                ),
                child: Text(context.tr('licenses')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
