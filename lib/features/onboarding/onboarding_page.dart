import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/providers.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/design_system.dart';
import '../../core/widgets/components.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});
  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final name = TextEditingController(),
      wallet = TextEditingController(),
      opening = TextEditingController(text: '0');
  final form = GlobalKey<FormState>();
  String code = 'UZS', type = 'personal';
  int step = 0;
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    wallet.dispose();
    opening.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const BrandMark(size: 48),
                      const SizedBox(width: 12),
                      const Text(
                        'MIZON',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                      DropdownButton<String>(
                        value: ref.watch(localeProvider),
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: 'uz', child: Text('UZ')),
                          DropdownMenuItem(value: 'uz_Cyrl', child: Text('ЎЗ')),
                          DropdownMenuItem(value: 'ru', child: Text('RU')),
                          DropdownMenuItem(value: 'en', child: Text('EN')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            ref.read(localeProvider.notifier).state = value;
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 52),
                  if (step == 0) ...[
                    Container(
                      height: 170,
                      alignment: Alignment.center,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 162,
                            height: 162,
                            decoration: BoxDecoration(
                              color: MizonColors.primary.withValues(alpha: .07),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Container(
                            width: 124,
                            height: 124,
                            decoration: BoxDecoration(
                              color: MizonColors.primary.withValues(alpha: .1),
                              borderRadius: BorderRadius.circular(36),
                            ),
                            child: const Center(
                              child: MIcon(
                                'wallet',
                                color: MizonColors.primary,
                                size: 64,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 10,
                            right: 48,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: MizonColors.income,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const MIcon('shield', color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),
                    Text(
                      context.tr('welcome'),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      context.tr('welcomeBody'),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.7,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final item in [
                          ('shield', 'security'),
                          ('goal', 'savings'),
                          ('analytics', 'analytics'),
                        ])
                          Chip(
                            avatar: MIcon(
                              item.$1,
                              size: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            label: Text(context.tr(item.$2)),
                            side: BorderSide.none,
                          ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    FilledButton(
                      onPressed: () => setState(() => step = 1),
                      child: Text(context.tr('getStarted')),
                    ),
                    TextButton(
                      onPressed: () => context.push('/module/backup'),
                      child: Text(context.tr('restoreBackup')),
                    ),
                  ] else ...[
                    Text(
                      context.tr('profiles'),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Text(context.tr('localOnly')),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: name,
                      decoration: InputDecoration(
                        labelText: context.tr('profileName'),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? context.tr('required')
                          : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: InputDecoration(
                        labelText: context.tr('profiles'),
                      ),
                      items: ['personal', 'family', 'businessProfile']
                          .map(
                            (key) => DropdownMenuItem(
                              value: key == 'businessProfile'
                                  ? 'business'
                                  : key,
                              child: Text(context.tr(key)),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => type = v!,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: code,
                      decoration: InputDecoration(
                        labelText: context.tr('baseCurrency'),
                      ),
                      items: Currency.defaults
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.code,
                              child: Text(c.code),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => code = v!,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: wallet,
                      decoration: InputDecoration(
                        labelText: context.tr('firstWallet'),
                        hintText: context.tr('cash'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: opening,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.tr('openingBalance'),
                      ),
                      validator: (value) {
                        try {
                          Money.parse(
                            value!,
                            Currency.defaults.singleWhere(
                              (c) => c.code == code,
                            ),
                          );
                          return null;
                        } catch (_) {
                          return context.tr('invalid');
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () async {
                              if (!form.currentState!.validate()) return;
                              setState(() => busy = true);
                              final repo = ref.read(repositoryProvider);
                              final walletName = wallet.text.trim().isEmpty
                                  ? context.tr('cash')
                                  : wallet.text.trim();
                              final ok = await runAction(context, () async {
                                await repo.createProfile(
                                  name: name.text,
                                  type: type,
                                  baseCode: code,
                                  walletName: walletName,
                                  openingMinor: Money.parse(
                                    opening.text,
                                    Currency.defaults.singleWhere(
                                      (c) => c.code == code,
                                    ),
                                  ).minor,
                                );
                                await repo.setSetting(
                                  'language',
                                  ref.read(localeProvider),
                                  scope: 'app',
                                );
                              }, success: false);
                              if (mounted) {
                                setState(() => busy = false);
                                if (ok && context.mounted) context.go('/');
                              }
                            },
                      child: busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(context.tr('continue')),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    context.tr('noNetwork'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
