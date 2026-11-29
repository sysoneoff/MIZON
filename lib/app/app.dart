import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/l10n/strings.dart';
import '../core/database/repository.dart';
import '../core/services/backup_service.dart';
import '../core/theme/design_system.dart';
import '../core/widgets/components.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/transactions/transaction_pages.dart';
import '../features/analytics/analytics_page.dart';
import '../features/planning/module_pages.dart';
import '../features/tools/tool_pages.dart';
import '../features/settings/settings_pages.dart';
import 'providers.dart';

class MizonApp extends ConsumerStatefulWidget {
  const MizonApp({super.key});
  @override
  ConsumerState<MizonApp> createState() => _MizonAppState();
}

class _MizonAppState extends ConsumerState<MizonApp>
    with WidgetsBindingObserver {
  late final GoRouter router;
  DateTime? paused;
  int? pausedMonotonic;
  bool reconciling = false;
  Timer? notificationDebounce;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final repo = ref.read(repositoryProvider);
    router = GoRouter(
      initialLocation: repo.profileId == null ? '/welcome' : '/',
      routes: [
        GoRoute(path: '/welcome', builder: (c, s) => const OnboardingPage()),
        StatefulShellRoute.indexedStack(
          builder: (c, s, shell) => _MainShell(shell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/', builder: (c, s) => const DashboardPage()),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/transactions',
                  builder: (c, s) => TransactionsPage(
                    key: ValueKey(s.uri.toString()),
                    initialFilters: s.uri.queryParameters,
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/analytics',
                  builder: (c, s) => const AnalyticsPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/menu', builder: (c, s) => const MenuPage()),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/add',
          pageBuilder: (c, s) => MaterialPage(
            fullscreenDialog: true,
            child: TransactionFormPage(
              initial: s.extra as Map<String, dynamic>?,
            ),
          ),
        ),
        GoRoute(path: '/parser', builder: (c, s) => const ParserPage()),
        GoRoute(
          path: '/transaction/:id',
          builder: (c, s) => TransactionDetailPage(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/module/:name',
          builder: (c, s) {
            final name = s.pathParameters['name']!;
            return switch (name) {
              'settings' ||
              'security' ||
              'help' ||
              'privacy' ||
              'about' => SettingsPage(section: name),
              'backup' ||
              'reports' ||
              'import' ||
              'export' => ToolPage(section: name),
              _ => ModulePage(module: name),
            };
          },
        ),
      ],
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _reconcile());
  }

  Future<void> _reconcile() async {
    if (reconciling || ref.read(lockedProvider)) return;
    reconciling = true;
    final repo = ref.read(repositoryProvider);
    try {
      await repo.catchUp();
      final notifications = ref.read(notificationProvider);
      if (!notifications.ready) await notifications.initialize();
      await notifications.reconcile(repo);
      await BackupService(repo).automaticBackup();
    } catch (_) {
      /* Tasks remain pending/failed for explicit local review. */
    } finally {
      reconciling = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    final repo = ref.read(repositoryProvider);
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (paused == null) {
        paused = DateTime.now();
        pausedMonotonic = await repo.security.monotonicMillis();
      }
      await repo.security.obscuredPreview(true);
    } else if (state == AppLifecycleState.resumed) {
      final seconds =
          int.tryParse(await repo.setting('auto_lock', scope: 'app') ?? '30') ??
          30;
      final monotonic = await repo.security.monotonicMillis();
      final elapsed = pausedMonotonic == null
          ? -1
          : monotonic - pausedMonotonic!;
      final wallElapsed = paused == null
          ? 0
          : DateTime.now().difference(paused!).inMilliseconds;
      if (paused != null &&
          (elapsed < 0 || wallElapsed < 0 || elapsed >= seconds * 1000) &&
          repo.profileId != null &&
          await repo.security.hasPin(repo.scope)) {
        if (mounted) ref.read(lockedProvider.notifier).state = true;
      }
      paused = null;
      pausedMonotonic = null;
      await repo.security.obscuredPreview(false);
      unawaited(_reconcile());
    }
  }

  @override
  void dispose() {
    notificationDebounce?.cancel();
    router.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(changesProvider, (previous, next) {
      if (!next.hasValue || ref.read(lockedProvider)) return;
      notificationDebounce?.cancel();
      notificationDebounce = Timer(const Duration(milliseconds: 400), () async {
        if (!mounted || ref.read(lockedProvider)) return;
        try {
          await ref
              .read(notificationProvider)
              .reconcile(ref.read(repositoryProvider));
        } catch (_) {
          /* Retry on the next foreground reconciliation. */
        }
      });
    });
    final language = ref.watch(localeProvider),
        mode = ref.watch(themeProvider),
        reduce = ref.watch(reduceMotionProvider);
    final locale = language == 'uz_Cyrl'
        ? const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl')
        : Locale(language);
    return MaterialApp.router(
      title: 'MIZON',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: mizonTheme(Brightness.light),
      darkTheme: mizonTheme(Brightness.dark),
      themeMode: switch (mode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      locale: locale,
      supportedLocales: const [
        Locale('uz'),
        Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
        Locale('ru'),
        Locale('en'),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
        child: FormatPreferences(
          values: ref.watch(formatPreferencesProvider),
          child: ref.watch(lockedProvider)
              ? _LockPage(onUnlocked: _reconcile)
              : child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _MainShell extends StatelessWidget {
  final StatefulNavigationShell shell;
  const _MainShell({required this.shell});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: shell,
    bottomNavigationBar: SafeArea(
      top: false,
      child: Container(
        height:
            80 +
            (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(0, 2) * 32,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).dividerColor.withValues(alpha: .08),
            ),
          ),
        ),
        child: Row(
          children: [
            _nav(context, 0, 'home', 'home'),
            _nav(context, 1, 'transactions', 'transactions'),
            Expanded(
              child: Center(
                child: Semantics(
                  label: context.tr('quickAdd'),
                  button: true,
                  child: Tooltip(
                    message: context.tr('quickAdd'),
                    child: Material(
                      color: MizonColors.primary,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => context.push('/add'),
                        child: const SizedBox(
                          width: 56,
                          height: 56,
                          child: Center(
                            child: MIcon('add', color: Colors.white, size: 28),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _nav(context, 2, 'analytics', 'analytics'),
            _nav(context, 3, 'menu', 'menu'),
          ],
        ),
      ),
    ),
  );
  Widget _nav(BuildContext context, int index, String key, String icon) {
    final selected = shell.currentIndex == index,
        color = selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: context.tr(key),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => shell.goBranch(
            index,
            initialLocation: shell.currentIndex == index,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MIcon(icon, color: color, size: 23),
                const SizedBox(height: 5),
                Text(
                  context.tr(key),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});
  @override
  Widget build(BuildContext context) => PageLayout(
    title: 'menu',
    child: Column(
      children: [
        Panel(
          color: MizonColors.primary,
          child: Row(
            children: [
              const BrandMark(size: 50),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MIZON',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('localOnly'),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (final group in [
          [
            ('wallets', 'wallet'),
            ('budgets', 'budget'),
            ('savings', 'goal'),
            ('debts', 'debt'),
            ('credits', 'credit'),
            ('subscriptions', 'subscription'),
          ],
          [
            ('calendar', 'calendar'),
            ('recurring', 'repeat'),
            ('categories', 'category'),
            ('currencies', 'currency'),
            ('profiles', 'profile'),
            ('members', 'profile'),
          ],
          [
            ('reports', 'report'),
            ('import', 'file'),
            ('export', 'file'),
            ('achievements', 'medal'),
            ('education', 'education'),
            ('reminders', 'bell'),
            ('templates', 'star'),
          ],
          [
            ('security', 'shield'),
            ('backup', 'backup'),
            ('settings', 'settings'),
            ('help', 'file'),
          ],
        ]) ...[
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (final item in group)
                  ListTile(
                    minTileHeight: 58,
                    leading: MIcon(
                      item.$2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      context.tr(item.$1),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: const MIcon('chevron', size: 18),
                    onTap: () => context.push('/module/${item.$1}'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          'MIZON 1.0.0 · SysOne',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('noNetwork'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class _LockPage extends ConsumerStatefulWidget {
  final VoidCallback onUnlocked;
  const _LockPage({required this.onUnlocked});
  @override
  ConsumerState<_LockPage> createState() => _LockPageState();
}

class _LockPageState extends ConsumerState<_LockPage> {
  final pin = TextEditingController();
  bool busy = false;
  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  Future<void> unlock({bool biometric = false}) async {
    setState(() => busy = true);
    await runAction(context, () async {
      final repo = ref.read(repositoryProvider);
      final allowed = biometric
          ? await repo.setting('biometrics') == 'true' &&
                await repo.security.authenticate('MIZON')
          : await repo.security.verifyPin(repo.scope, pin.text);
      await repo.audit(
        'security',
        repo.scope,
        allowed ? 'unlock_success' : 'unlock_denied',
        data: {'method': biometric ? 'biometric' : 'pin'},
      );
      pin.clear();
      if (!allowed) throw StateError('Invalid PIN or biometrics');
      if (mounted) {
        ref.read(lockedProvider.notifier).state = false;
        widget.onUnlocked();
      }
    }, success: false);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              children: [
                const BrandMark(size: 80),
                const SizedBox(height: 30),
                Text(
                  'MIZON',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 12,
                  decoration: InputDecoration(labelText: context.tr('pin')),
                  onSubmitted: (_) => busy ? null : unlock(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy ? null : unlock,
                    child: Text(context.tr('unlock')),
                  ),
                ),
                TextButton.icon(
                  onPressed: busy ? null : () => unlock(biometric: true),
                  icon: const Icon(Icons.fingerprint),
                  label: Text(context.tr('biometrics')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
