# Test report — 2026-11-29

## Observed result

**226 automated host tests passed: 107 pure Dart/domain tests and 119 Flutter/widget/repository/security tests. Flutter Analyze reported no issues.** No Android APK/AAB build, emulator run, Xcode build or physical-device test was executed. A common route-render assertion does not prove every feature/control acceptance criterion.

| Check | Actual result | Evidence |
|---|---|---|
| Pure Dart finance/parser/planning/statistics | 107 passed | `evidence/core-tests-final.txt` |
| Flutter widgets, real SQLCipher repository, migrations, security, backup and stress | 119 passed | `evidence/flutter-tests-final.txt` |
| Static analysis, fatal infos | No issues found | `evidence/analyze-final.txt` |
| Dart formatting | 48 files, 0 changes | `evidence/format-final.txt` |
| Generated schema reproducibility | PASS, regenerated/formatted bytes equal | `tool/embed_schema.py`, `evidence/schema-reproducibility.json` |
| Standalone repository performance rerun | PASS; 100,017 rows | `evidence/flutter-host-performance-log.txt`, JSON |
| Independent SQL stress/crash/recovery | Seven assertions PASS; 100,031 rows | `evidence/host-benchmark.json` |
| Static offline source/manifest policy | PASS; built manifest NOT RUN | `evidence/offline-audit.json` |
| Resolved Dart/Flutter license collection | 126 bundled, no unresolved files | `evidence/dependency-licenses.json` |
| Three workflow YAML files | Parse PASS; execution NOT RUN | `evidence/workflow-syntax.json` |

The standalone performance rerun is already part of the Flutter suite and is **not counted a second time** in the total. Python checks, analyzer and syntax checks are separate checks, not additional Dart test counts. Historical troubleshooting logs, if retained, are under `evidence/history`; only the final logs above establish this result.

## Executed coverage and limits

| Area | Assertions executed on the host | Remaining boundary |
|---|---|---|
| Money/ledger/currency | Exact integer parsing, bounds, half-even conversion, native/book balance, invalid posting rollback, immutable history, source-denomination FX and carrying-value disposal | Native ABI and shipped binary audit |
| Wallets/transactions | Opening equity, fee transfers, refunds, split allocation, status/revisions, tags, search/cursors, profile isolation, cache rebuild and atomic batch undo | Every editor gesture/error state not individually accepted |
| Planning | Budget/member/category intersections and rollover policy; savings transfers; borrowed/lent principal and partial payments; annuity/differentiated/early repayment; recurrence/leap/month-end dedup, retries and subscriptions | Reboot, OS scheduling and complete calendar UI acceptance |
| Parser/analytics/habits | Four-language rule samples, unclear amount/date handling, fuzzy rules, statistical sufficiency gates, frequency rules, habits and essential-spend protections | Language dictionaries are finite; forecasts are estimates |
| Database migration | Real SQLCipher file, preserved v1 journal through v6, failed migration rollback, future-version rejection, plain SQLite rejection, integer/range/JSON guards | Android/iOS plugin linkage, OS kill and storage failure on devices |
| Security/backup/files | Correct/wrong PIN, cooldown clock mocks, authenticated container/work-factor tampering, old format, wrong password, attachment AAD/tampering, full database/settings/attachment roundtrip, restore rollback; all-profile grant/expiry and automatic-approval revocation | Keystore/Keychain/biometric hardware, file-provider cleanup and screenshot/backup exclusion |
| Import/export/reports | CSV parsing/mapping/formula escaping, XLSX roundtrip, atomic import undo; real data totals and local PDF/XLSX output | All external bank layouts, report visual approval and OS share/export flows |
| UI/localization/accessibility | Real dashboard data, onboarding, four locales, light/dark, small screen/large font, navigation, parser review, keypad save and foreign-currency precision | No complete per-control acceptance, TalkBack/VoiceOver or native-language proofreading |
| Recovery/stress/offline | Two actual encrypted databases over 100k transactions, host process-kill rollback, failed DDL rollback and static absence of runtime network calls | Phone reboot/power interruption, release packet capture and physical-device performance |

See the exact `test/` and `packages/finance_core/test/` assertions for normal/boundary/failure cases. No claim of 100% code coverage or 100% per-feature acceptance is made. `FEATURE_COMPLETION_MATRIX.md` retains source-only and partial qualifications.

## Reproduce

Use locked dependencies with Flutter 3.38.5. Run `bash tool/ci_sqlcipher.sh`, then:

```sh
flutter analyze --no-pub --fatal-infos
MIZON_SQLCIPHER_PATH="$PWD/.ci/libmizon-sqlcipher.so" flutter test --no-pub --reporter expanded
(cd packages/finance_core && dart test --reporter expanded)
MIZON_SQLCIPHER_PATH="$PWD/.ci/libmizon-sqlcipher.so" python3 tool/host_benchmark.py
python3 tool/audit_offline.py
```

Set the CI/BOT/analytics suppression environment described in `BUILD_GUIDE.md` for an automated runner. The supplied GitHub workflows capture fresh run logs and fail on check/build failure. They have not been dispatched from this workspace. Follow the separate native protocol and do not treat host success as a release certificate.
