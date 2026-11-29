import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../database/repository.dart';
import '../l10n/strings.dart';
import 'package:finance_core/finance_core.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();
  bool ready = false;
  Future<void>? _queue;
  Future<void> initialize() async {
    tzdata.initializeTimeZones();
    try {
      final zone = await const MethodChannel(
        'uz.sysone.mizon/privacy',
      ).invokeMethod<String>('timezone');
      if (zone != null) tz.setLocalLocation(tz.getLocation(zone));
    } on MissingPluginException {
      return;
    }
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    ready = true;
  }

  Future<bool> requestPermission() async {
    if (!ready) await initialize();
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return await plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true) ??
        false;
  }

  Future<void> reconcile(MizonRepository repository) {
    final previous = _queue;
    final operation = () async {
      if (previous != null) {
        try {
          await previous;
        } catch (_) {
          /* A later pass can retry a failed schedule. */
        }
      }
      await _performReconciliation(repository);
    }();
    _queue = operation;
    return operation;
  }

  Future<void> _performReconciliation(MizonRepository repository) async {
    if (!ready) return;
    final active = repository.profileId;
    await plugin.cancelAll();
    if (active == null) return;
    try {
      if (await repository.setting('notifications') != 'true') return;
      await _automaticReminders(repository, active);
      if (repository.profileId != active) return;
      final locale = await repository.setting('language', scope: 'app') ?? 'uz';
      final details =
          await repository.setting('notification_details') == 'true';
      final rows = await repository.db.rows(
        'SELECT * FROM reminders WHERE profile_id=? AND enabled=1 AND (notified_at IS NULL OR due_at>?) ORDER BY due_at LIMIT 60',
        [active, DateTime.now().millisecondsSinceEpoch],
      );
      for (final row in rows) {
        if (repository.profileId != active) return;
        final body = details
            ? row['title'] as String
            : textFor(locale, 'privateReminder');
        final due = DateTime.fromMillisecondsSinceEpoch(number(row, 'due_at'));
        if (due.isBefore(DateTime.now())) {
          if (row['notified_at'] == null) {
            await plugin.show(
              number(row, 'notification_id'),
              'MIZON',
              body,
              _details,
            );
            await repository.db.updateRow(
              'reminders',
              row['id'] as String,
              repository.scope,
              {'notified_at': DateTime.now().millisecondsSinceEpoch},
            );
          }
        } else {
          await plugin.zonedSchedule(
            number(row, 'notification_id'),
            'MIZON',
            row['title'] as String,
            tz.TZDateTime.from(due, tz.local),
            _details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          );
        }
      }
    } finally {
      if (repository.profileId != active) await plugin.cancelAll();
    }
  }

  Future<void> _automaticReminders(MizonRepository repo, String active) async {
    final locale = await repo.setting('language', scope: 'app') ?? 'uz';
    final valid = <String>{};
    Future<void> ensure(
      String type,
      String id,
      DateTime due,
      String title,
    ) async {
      if (repo.profileId != active) {
        throw StateError('Notification profile changed');
      }
      if (await repo.setting('notify_$type') == 'false') return;
      final at = due.millisecondsSinceEpoch;
      valid.add('$type|$id|$at');
      final exists = await repo.db.rows(
        'SELECT id FROM reminders WHERE profile_id=? AND source_type=? AND source_id=? AND due_at=?',
        [active, type, id, at],
      );
      if (exists.isNotEmpty) return;
      final used = (await repo.db.rows(
        'SELECT coalesce(max(notification_id),0) n FROM reminders',
      )).single;
      if (repo.profileId != active) {
        throw StateError('Notification profile changed');
      }
      await repo.db.insert('reminders', {
        'id': newId(),
        'profile_id': active,
        'title': title,
        'body': textFor(locale, 'localOnly'),
        'due_at': at,
        'source_type': type,
        'source_id': id,
        'notification_id': number(used, 'n') + 1,
      });
    }

    DateTime due(String iso, int before) => DateTime.parse(
      iso,
    ).subtract(Duration(days: before)).add(const Duration(hours: 9));
    for (final debt in await repo.records('debts')) {
      if (await repo.debtRemaining(debt) > 0) {
        await ensure(
          'debts',
          debt['id'] as String,
          due(debt['due_date'] as String, 1),
          '${textFor(locale, 'debts')}: ${debt['name']}',
        );
      }
    }
    for (final loan in await repo.records('loans')) {
      for (final part in await repo.loanSchedule(loan['id'] as String)) {
        if (part['transaction_status'] != 'posted') {
          await ensure(
            'credits',
            part['id'] as String,
            due(part['due_date'] as String, 1),
            '${textFor(locale, 'credits')}: ${loan['name']}',
          );
        }
      }
    }
    for (final subscription in await repo.records('subscriptions')) {
      if (subscription['active'] == 1) {
        await ensure(
          'subscriptions',
          subscription['id'] as String,
          due(subscription['next_date'] as String, 1),
          '${textFor(locale, 'subscriptions')}: ${subscription['name']}',
        );
      }
    }
    for (final goal in await repo.records('savings_goals')) {
      if (goal['archived'] == 0 &&
          await repo.goalBalance(goal) < number(goal, 'target_minor')) {
        await ensure(
          'savings',
          goal['id'] as String,
          due(goal['due_date'] as String, 7),
          '${textFor(locale, 'savings')}: ${goal['name']}',
        );
      }
    }
    for (final budget in await repo.records('budgets')) {
      if (budget['archived'] == 1 ||
          (budget['start_date'] as String).compareTo(isoDay(DateTime.now())) >
              0 ||
          (budget['end_date'] as String).compareTo(isoDay(DateTime.now())) <
              0) {
        continue;
      }
      final status = await repo.budgetStatus(budget);
      for (final threshold in status.crossedThresholds) {
        await ensure(
          'budgets',
          '${budget['id']}:${budget['start_date']}:$threshold',
          due(budget['start_date'] as String, 0),
          '${textFor(locale, 'budgets')}: ${budget['name']} · $threshold%',
        );
      }
    }
    final today = civil(DateTime.now());
    for (var i = 0; i < 7; i++) {
      final date = today.add(Duration(days: i));
      if (await repo.setting('daily_reminder') == 'true') {
        await ensure(
          'daily',
          isoDay(date),
          date.add(const Duration(hours: 21)),
          textFor(locale, 'transactions'),
        );
      }
      if (date.weekday == DateTime.monday &&
          await repo.setting('weekly_reminder') == 'true') {
        await ensure(
          'weekly',
          isoDay(date),
          date.add(const Duration(hours: 19)),
          textFor(locale, 'analytics'),
        );
      }
      if (date.day == 1 && await repo.setting('monthly_reminder') == 'true') {
        await ensure(
          'monthly',
          isoDay(date),
          date.add(const Duration(hours: 19)),
          textFor(locale, 'reports'),
        );
      }
    }
    for (final old in await repo.db.rows(
      "SELECT * FROM reminders WHERE profile_id=? AND source_type<>'custom' AND notified_at IS NULL",
      [active],
    )) {
      if (!valid.contains(
        '${old['source_type']}|${old['source_id']}|${old['due_at']}',
      )) {
        await repo.db.updateRow('reminders', old['id'] as String, active, {
          'enabled': 0,
        });
      }
    }
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'mizon_finance',
      'MIZON reminders',
      channelDescription: 'Local financial reminders',
      importance: Importance.defaultImportance,
      visibility: NotificationVisibility.private,
    ),
    iOS: DarwinNotificationDetails(),
  );
}
