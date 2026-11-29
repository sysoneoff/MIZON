# MIZON 1.0.0

**SysOne · Your Money. Your Control.**

Local personal, family and business finance for Android, with iOS platform source. Flutter, Riverpod, Drift and real SQLCipher. No account registration, backend, remote API, cloud sync, advertising or telemetry is implemented.

**Release status: production qualification is not complete.** This source contains functioning screens and local financial services across the 26 requested modules. Host verification is recorded in [TEST_REPORT.md](TEST_REPORT.md). Android APK/AAB, iOS compilation, physical-device benchmarks and the device security protocol have not been executed in this workspace. No APK or AAB is represented as delivered.

Read [FEATURE_COMPLETION_MATRIX.md](FEATURE_COMPLETION_MATRIX.md) for feature-specific evidence and limitations. A rendered route is not proof that every control or platform integration has been exercised.

## Run and build

Use Flutter **3.38.5** and its bundled Dart SDK. Android minimum SDK **24**; iOS deployment target **15.0**. Java **17** is selected in Actions. Dependencies are locked; the encryption bridge is deliberately pinned and must not be blindly upgraded.

```sh
flutter pub get --enforce-lockfile
flutter run --flavor qa
```

QA uses `uz.sysone.mizon.qa`; production uses `uz.sysone.mizon`. The QA flavor contains the same financial functionality and empty initial data, with a separate application identifier and debug signing for installation. It does not load demo data.

[BUILD_GUIDE.md](BUILD_GUIDE.md) describes GitHub Actions, signing secrets and artifact retrieval. A repository/account must be selected before the source can be pushed and Actions run. Production signing requires an owner-controlled upload key; no private signing key is included.

## Verify

```sh
python3 tool/embed_schema.py
# Format the generated schema before comparing it with version control.
dart format lib/core/database/schema.dart
flutter analyze --no-pub --fatal-infos
bash tool/ci_sqlcipher.sh
MIZON_SQLCIPHER_PATH="$PWD/.ci/libmizon-sqlcipher.so" flutter test --no-pub --reporter expanded
(cd packages/finance_core && dart pub get --enforce-lockfile && dart test)
python3 tool/audit_offline.py
MIZON_SQLCIPHER_PATH="$PWD/.ci/libmizon-sqlcipher.so" python3 tool/host_benchmark.py
```

`CI=true BOT=true FLUTTER_SUPPRESS_ANALYTICS=true DART_SUPPRESS_ANALYTICS=true` is set throughout the supplied workflows. Flutter itself downloads build dependencies in CI; the release application has no networking permission or network implementation.

## What is stored

Money uses bounded integer minor units and exact rational conversion. Ledger postings are immutable, balanced in every native currency and in the profile's book currency. Opening balances, transfers, savings and borrowed principal are excluded from ordinary income/expense totals. Separate fees and interest have their own entries. Manual rates are dated and retained with each posting.

SQLCipher encrypts the database. OS-protected random keys are never hardcoded. Attachments use authenticated AES-GCM. Portable backups contain database records, settings and attachments in a password-encrypted, authenticated envelope. Full-device backup/restore/erase requires the PINs of every protected profile. Automatic backup approval is invalidated by profile/PIN changes. PIN and biometric credentials remain device-local; configure security on the target device after a restore.

## Documentation

| Document | Purpose |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | Actual layers, state, services and transaction boundaries |
| [DATABASE_SCHEMA.md](DATABASE_SCHEMA.md) | Tables, constraints, indexes and migration policy |
| [FINANCE_ENGINE.md](FINANCE_ENGINE.md) | Accounting, rounding, loans, forecasts and recurring rules |
| [UI_UX_GUIDELINES.md](UI_UX_GUIDELINES.md) | Tokens, components, navigation, accessibility and screen states |
| [SECURITY_REPORT.md](SECURITY_REPORT.md) | Protections, evidence, threat boundaries and pending audits |
| [PERFORMANCE_REPORT.md](PERFORMANCE_REPORT.md) | Measured host results and unmeasured device targets |
| [TEST_REPORT.md](TEST_REPORT.md) | Commands, actual results and coverage boundaries |
| [FEATURE_COMPLETION_MATRIX.md](FEATURE_COMPLETION_MATRIX.md) | Per-feature implementation and verification status |
| [USER_GUIDE_UZ.md](USER_GUIDE_UZ.md) | Offline user instructions in Uzbek |
| [BUILD_GUIDE.md](BUILD_GUIDE.md) | Actions, Android flavors, signing and iOS checks |
| [FINAL_PRODUCTION_REPORT.md](FINAL_PRODUCTION_REPORT.md) | Current release gate and missing release evidence |
| [DESIGN_RESEARCH.md](DESIGN_RESEARCH.md) | Reference access, findings and original design decisions |
| [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) | Bundled resolved package and font license notices |

Generated source and branding can be reproduced with `tool/embed_schema.py` and `tool/generate_brand.py`. `tool/package_source.py` excludes build caches, local SDK paths and signing material. Verification fixtures live only in tests; screenshots in `evidence/screens` are test output and are not application assets.
