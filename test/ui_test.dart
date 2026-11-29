import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mizon/app/app.dart';
import 'package:mizon/app/providers.dart';
import 'package:mizon/core/database/repository.dart';
import 'package:mizon/core/l10n/strings.dart';
import 'package:mizon/features/dashboard/dashboard_page.dart';
import 'package:mizon/features/onboarding/onboarding_page.dart';
import 'package:mizon/core/theme/design_system.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'test_support.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
  }
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    await loader.load();
  });
  late MizonRepository repo;
  setUp(() async {
    repo = await testRepository();
  });
  tearDown(() async => cleanRepository(repo));
  Future<void> mount(
    WidgetTester tester, {
    String language = 'en',
    String theme = 'light',
    double scale = 1,
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(repo),
          localeProvider.overrideWith((ref) => language),
          themeProvider.overrideWith((ref) => theme),
        ],
        child: const RepaintBoundary(
          key: ValueKey('capture'),
          child: MizonApp(),
        ),
      ),
    );
    await settle(tester);
  }

  for (final language in ['uz', 'uz_Cyrl', 'ru', 'en']) {
    for (final theme in ['light', 'dark']) {
      testWidgets('dashboard $language $theme loads real data', (tester) async {
        await mount(tester, language: language, theme: theme);
        expect(find.byType(DashboardPage), findsOneWidget);
        expect(
          tester.getSize(find.byType(DashboardPage)).height,
          greaterThan(500),
        );
        expect(tester.takeException(), isNull);
        expect(find.textContaining('1 000 000'), findsWidgets);
      });
    }
  }
  testWidgets('320 dp screen and large text remain usable', (tester) async {
    await mount(tester, width: 320, scale: 1.6);
    expect(tester.takeException(), isNull);
    await tester.dragFrom(const Offset(160, 500), const Offset(0, -400));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
  testWidgets('primary navigation meets Android touch target guideline', (
    tester,
  ) async {
    await mount(tester);
    final handle = tester.ensureSemantics();
    expect(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
  testWidgets('onboarding requires no registration or network', (tester) async {
    final profiles = await repo.listProfiles();
    expect(profiles.length, 1);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(repo),
          localeProvider.overrideWith((ref) => 'en'),
        ],
        child: MaterialApp(
          theme: mizonTheme(Brightness.light),
          locale: const Locale('en'),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en')],
          home: const OnboardingPage(),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Your Money. Your Control.'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('every module route renders without placeholder pages', (
    tester,
  ) async {
    await mount(tester);
    final router = GoRouter.of(tester.element(find.byType(DashboardPage)));
    for (final name in [
      'wallets',
      'budgets',
      'savings',
      'debts',
      'credits',
      'subscriptions',
      'calendar',
      'categories',
      'currencies',
      'profiles',
      'members',
      'recurring',
      'achievements',
      'education',
      'reminders',
      'templates',
      'settings',
      'security',
      'backup',
      'reports',
      'import',
      'export',
      'help',
      'privacy',
      'about',
    ]) {
      router.go('/module/$name');
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'Route $name');
      expect(find.textContaining('TODO'), findsNothing);
    }
  });
  testWidgets('capture real application dashboard for design review', (
    tester,
  ) async {
    final wallet = (await repo.wallets()).single['id'] as String;
    await repo.saveTransaction(
      TransactionInput(
        kind: 'income',
        title: 'Project payment',
        walletId: wallet,
        categoryId: await repo.categoryId('business', type: 'income'),
        amountMinor: 450000000,
        date: DateTime.now(),
      ),
    );
    await repo.saveTransaction(
      TransactionInput(
        kind: 'expense',
        title: 'Groceries',
        walletId: wallet,
        categoryId: await repo.categoryId('food'),
        amountMinor: 18500000,
        date: DateTime.now(),
      ),
    );
    await repo.saveTransaction(
      TransactionInput(
        kind: 'expense',
        title: 'Transport',
        walletId: wallet,
        categoryId: await repo.categoryId('transport'),
        amountMinor: 4000000,
        date: DateTime.now(),
      ),
    );
    await mount(tester);
    expect(tester.takeException(), isNull);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2),
          bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final folder = Directory('evidence/screens');
      await folder.create(recursive: true);
      await File(
        '${folder.path}/dashboard-light.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  });
  testWidgets('quick add native keyboard saves a real ledger transaction', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.byTooltip('Quick add'));
    await settle(tester);
    final field = find.byKey(const ValueKey('transactionAmount'));
    await tester.ensureVisible(field);
    expect(
      tester.widget<TextField>(field).keyboardType,
      const TextInputType.numberWithOptions(decimal: true),
    );
    expect(find.widgetWithText(TextButton, '7'), findsNothing);
    await tester.enterText(field, '7');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.scrollUntilVisible(
      save,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(save);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect((await repo.totals(DateTime(1900), DateTime(2200)))['expense'], 700);
    expect(await repo.totalBalance(), 99999300);
  });
  testWidgets('parser drafts never save before explicit review', (
    tester,
  ) async {
    await mount(tester);
    GoRouter.of(tester.element(find.byType(DashboardPage))).go('/parser');
    await settle(tester);
    await tester.enterText(
      find.byType(TextField).first,
      'Benzin 150 ming, ovqat 45 ming',
    );
    await tester.tap(find.text('Parse text'));
    await settle(tester);
    expect((await repo.transactions()).length, 1);
    expect(
      find.widgetWithText(OutlinedButton, 'Review and confirm'),
      findsNWidgets(2),
    );
    expect(tester.takeException(), isNull);
  });
  test('all localization entries provide three nonempty source languages', () {
    for (final entry in translations.entries) {
      expect(entry.value.length, 3, reason: entry.key);
      expect(
        entry.value.every((s) => s.trim().isNotEmpty),
        true,
        reason: entry.key,
      );
      expect(textFor('uz_Cyrl', entry.key), isNotEmpty);
    }
  });
  testWidgets(
    'main analytics and transaction screens render real ledger results',
    (tester) async {
      final wallet = (await repo.wallets()).single['id'] as String;
      await repo.saveTransaction(
        TransactionInput(
          kind: 'expense',
          title: 'Visible expense',
          walletId: wallet,
          categoryId: await repo.categoryId('food'),
          amountMinor: 12345,
          date: DateTime.now(),
        ),
      );
      await mount(tester);
      final router = GoRouter.of(tester.element(find.byType(DashboardPage)));
      router.go('/analytics');
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Spending breakdown'), findsOneWidget);
      router.go('/transactions');
      await settle(tester);
      expect(find.text('Visible expense'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'parser amount uses destination precision rather than the base wallet precision',
    (tester) async {
      await repo.db.insert('currencies', {
        'code': 'JPY',
        'decimals': 0,
        'name': 'JPY',
      });
      await repo.createProfile(
        name: 'JPY owner',
        type: 'personal',
        baseCode: 'JPY',
        walletName: 'Yen',
      );
      await repo.createWallet(name: 'Dollar', code: 'USD', type: 'cash');
      await mount(tester);
      final router = GoRouter.of(tester.element(find.byType(DashboardPage)));
      router.go(
        '/add',
        extra: {
          'kind': 'expense',
          'title': 'Parsed dollars',
          'amountMinor': 5000,
          'currency': 'USD',
          'categoryKey': 'food',
        },
      );
      await settle(tester);
      expect(find.text('50.00'), findsOneWidget);
      expect(find.text('5000'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'Cyrillic copy preserves brand/technical tokens and curated loanwords',
    () {
      expect(
        uzCyrillic('MIZON va SysOne: PIN, PDF, XLSX'),
        'MIZON ва SysOne: PIN, PDF, XLSX',
      );
      expect(uzCyrillic('Budjet va Eslatmalar'), 'Бюджет ва Эслатмалар');
      expect(uzCyrillic('Yevro, tranzaksiyalar'), 'Евро, транзакциялар');
    },
  );
}
