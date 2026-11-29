"""Write reports from successful, current host evidence; never certify native runs."""
from pathlib import Path
import argparse
import datetime
import json
import re

ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / 'evidence'
DATE = '2026-11-29'
parser = argparse.ArgumentParser()
parser.add_argument('--ci-summary', action='store_true')
args = parser.parse_args()


def passed_count(filename):
    text = (EVIDENCE / filename).read_text()
    matches = re.findall(r'\+(\d+): All tests passed!', text)
    if len(matches) != 1 or re.search(r'\[E\]|Some tests failed|EXCEPTION CAUGHT', text):
        raise SystemExit(f'{filename} is not one clean successful run')
    return int(matches[0])


def read_json(filename):
    return json.loads((EVIDENCE / filename).read_text())


core = passed_count('core-tests-final.txt')
flutter = passed_count('flutter-tests-final.txt')
assert 'No issues found!' in (EVIDENCE / 'analyze-final.txt').read_text()
assert '(0 changed)' in (EVIDENCE / 'format-final.txt').read_text()
repo = read_json('flutter-host-performance.json')
sql = read_json('host-benchmark.json')
offline = read_json('offline-audit.json')
if args.ci_summary:
    assert repo['transactions'] > 100000 and sql['transactions'] > 100000
    assert all(sql['checks'].values()) and not offline['errors']
    summary = {
        'generated_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
        'scope': 'This CI verification job only; native build is a separate job',
        'release_qualification': 'INCOMPLETE — native/device gates are separate',
        'host_tests': {'core_passed': core, 'flutter_passed': flutter,
                       'total_distinct_suite_tests': core + flutter},
        'analyze': 'PASS — No issues found',
        'format': 'PASS — zero changes',
        'stress_rows': {'drift_repository': repo['transactions'], 'direct_sql': sql['transactions']},
        'offline': offline,
        'native_device_protocol': 'NOT ATTESTED BY THIS HOST JOB',
    }
    (EVIDENCE / 'verification-summary.json').write_text(json.dumps(summary, indent=2) + '\n')
    print(json.dumps(summary, indent=2))
    raise SystemExit(0)
licenses = read_json('dependency-licenses.json')
workflows = read_json('workflow-syntax.json')
assert repo['transactions'] > 100000 and sql['transactions'] > 100000
assert all(sql['checks'].values()) and not offline['errors'] and not licenses['unresolved']
matrix = (ROOT / 'FEATURE_COMPLETION_MATRIX.md').read_text()
counts = {name: len(re.findall(r'\| \*\*' + re.escape(name) + r'\*\* \|', matrix))
          for name in ['SOURCE', 'NATIVE PENDING', 'PARTIAL']}
assert sum(counts.values()) > 300


def timing_rows(data, names):
    return '\n'.join(f'| {label} | {data[key]["median_ms"]:.3f} | '
                     f'{data[key]["p95_ms"]:.3f} | {data[key]["samples"]} |'
                     for key, label in names)


performance = f'''# Performance report — {DATE}

## Scope

These measurements ran on this Linux x86_64 execution host with Flutter 3.38.5 and real **SQLCipher {repo['sqlcipher']}**. They are host test/SQL measurements, not Android release or iPhone benchmarks. Shared-runner scheduling, debug/JIT test execution, cache state and storage differ from a user's phone. No physical device or profiler was connected.

## Drift repository stress run

`test/performance_test.dart` seeds 100,001 balanced expense transactions, rebuilds summaries, then saves 15 additional transactions through the real repository. Including the opening balance, the final database has **{repo['transactions']:,} transactions**. Ledger integrity, foreign keys, cached balances and expected wallet balance are asserted. Seed plus summary rebuild took **{repo['seed_seconds']:.3f} s**.

| Operation | Median, ms | Empirical P95, ms | Samples |
|---|---:|---:|---:|
{timing_rows(repo, [('repository_save','Repository transaction save'), ('repository_search','Repository title search, first 60 matches'), ('monthly_totals','Monthly totals from daily summaries'), ('cursor_page','First 60 transactions')])}

Save includes Drift/isolate calls, encrypted SQLite, validation, balanced journal posting, audit data, account-cache updates and affected daily/monthly summary work. Search measures a bounded returned page, not rendering every result. Monthly totals read precomputed ledger-derived summaries; this is not PDF generation or a full-screen render. P95 is the sorted sample at floor(0.95 × (n − 1)); 15 samples provide only a coarse tail estimate. The result file states the exact sample counts.

## Direct encrypted SQL/recovery run

`tool/host_benchmark.py` uses the actual migrated schema and SQLCipher C library. It inserts 100,001 expenses and 30 timed postings: **{sql['transactions']:,} transactions**, with seed time **{sql['seed_seconds']:.3f} s**. Direct SQL save excludes Dart/repository aggregate work and must not replace the repository timing above.

| Operation | Median, ms | Empirical P95, ms | Samples |
|---|---:|---:|---:|
{timing_rows(sql, [('save','Encrypted SQL save and posting triggers'), ('search','SQL matching-row count'), ('monthly_summary_query','Daily-summary sum'), ('cursor_page','Prepare/step first row of a 60-row cursor'), ('wallet_balance','Account-balance cache lookup')])}

The cursor SQL harness steps the first row rather than materializing the whole page; use the repository result for full page retrieval. The second harness also checks ledger balance, foreign keys, encrypted file header, plaintext/wrong-key rejection, a child-process kill during an uncommitted write, and failed DDL rollback. All seven checks passed. This simulates a host process crash, not a phone reboot, power loss or Flutter activity kill.

## Device targets

| Requested target | Qualification |
|---|---|
| Cold start ≤ 2 s | **NOT RUN** |
| Transaction save ≤ 100 ms | Host results above; **NOT DEVICE-VERIFIED** |
| Search ≤ 200 ms | Host results above; **NOT DEVICE-VERIFIED** |
| Monthly report ≤ 300 ms | Summary query measured; complete report/device latency **NOT RUN** |
| 60 FPS | **NOT RUN** |
| ≥ 100,000 transactions | **PASS on encrypted host databases**, not a phone |
| Zero runtime external requests | Static source/permission scan **PASS**; release merged manifest and packet capture **NOT RUN** |

Implemented optimizations include database isolate, WAL/FULL durability, indexed profile/date/status and ledger lookups, keyset pagination, lazy lists, debounced search, scoped Riverpod rebuilds, bounded query cache, coalesced batch invalidation, changed-period aggregation, chart point reduction, image resizing and local assets. The ledger remains authoritative; summaries and cached balances can be rebuilt.

Raw evidence: `evidence/flutter-host-performance.json`, `evidence/flutter-host-performance-log.txt`, `evidence/host-benchmark.json`, `evidence/host-benchmark-log.txt`. Follow `DEVICE_AUDIT_PROTOCOL.md` in release/profile mode on low/mid-range phones before claiming the requested device targets.
'''

tests = f'''# Test report — {DATE}

## Observed result

**{core + flutter} automated host tests passed: {core} pure Dart/domain tests and {flutter} Flutter/widget/repository/security tests. Flutter Analyze reported no issues.** No Android APK/AAB build, emulator run, Xcode build or physical-device test was executed. A common route-render assertion does not prove every feature/control acceptance criterion.

| Check | Actual result | Evidence |
|---|---|---|
| Pure Dart finance/parser/planning/statistics | {core} passed | `evidence/core-tests-final.txt` |
| Flutter widgets, real SQLCipher repository, migrations, security, backup and stress | {flutter} passed | `evidence/flutter-tests-final.txt` |
| Static analysis, fatal infos | No issues found | `evidence/analyze-final.txt` |
| Dart formatting | 48 files, 0 changes | `evidence/format-final.txt` |
| Generated schema reproducibility | PASS, regenerated/formatted bytes equal | `tool/embed_schema.py`, `evidence/schema-reproducibility.json` |
| Standalone repository performance rerun | PASS; {repo['transactions']:,} rows | `evidence/flutter-host-performance-log.txt`, JSON |
| Independent SQL stress/crash/recovery | Seven assertions PASS; {sql['transactions']:,} rows | `evidence/host-benchmark.json` |
| Static offline source/manifest policy | PASS; built manifest NOT RUN | `evidence/offline-audit.json` |
| Resolved Dart/Flutter license collection | {licenses['bundled_packages']} bundled, no unresolved files | `evidence/dependency-licenses.json` |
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
'''

final = f'''# Final production report — MIZON 1.0.0

Status date: **{DATE}**. Developer: **SysOne**. Slogan: **Your Money. Your Control.**

## Release decision

**Production qualification is incomplete. Do not publish this source as a certified production release yet.** The implementation contains local functionality and original UI across all 26 module groups, but source presence and host passes do not satisfy the full definition of done. There is no APK, AAB or iOS binary in this delivery. No GitHub repository was selected or modified and no Actions run occurred.

## Delivered work

Flutter/Riverpod/GoRouter mobile source with iOS project, Drift/SQLCipher database and six migrations; double-entry finance and rule-based parser engines; local profiles, wallets, transactions, planning, charts/reports, import/export, authenticated files and portable backup; local security/notification platform adapters; four locale options and light/dark/system themes. Initial release data contains currencies/categories only, without sample financial transactions or fabricated indicators.

Original flat geometric M identity, vector masters, 1024px icon, local SVG icon pack, Android adaptive/monochrome launcher and branded splash assets, iOS app icons and local Inter fonts are included. No network-loaded font or icon is required. The selected design reference was inspected only to the extent described in `DESIGN_RESEARCH.md`; unavailable reference images are not represented as reviewed.

Source package includes the requested README, architecture/database/finance/UI/security/performance/test/feature/user/build reports, normalized schema, migrations, locked dependencies, automated tests and three GitHub Actions workflows. QA builds have a separate install ID and debug signing; production signing is strictly owner-controlled with required secrets.

## Evidence

| Item | Observed state |
|---|---|
| Pure domain and Flutter suites | **{core + flutter} tests passed** ({core} + {flutter}) |
| Flutter Analyze | **No issues found** |
| Actual encryption | SQLCipher {repo['sqlcipher']}; wrong key/plain SQLite rejected on host |
| Encrypted stress databases | {repo['transactions']:,} repository rows; {sql['transactions']:,} direct-SQL rows |
| Full backup/restore | Host roundtrip, wrong password/tampering, attachments and rollback passed |
| Runtime networking | Static source scan PASS; native release/packet evidence pending |
| Android APK/AAB and iOS build | **NOT RUN** |
| Physical device, biometric, notification, reboot, 60 FPS | **NOT RUN** |

Measured host timings and their scope appear in `PERFORMANCE_REPORT.md`; they are not phone benchmarks. Exact commands/logs and test boundaries appear in `TEST_REPORT.md`.

## Per-feature qualification

The matrix lists **{sum(counts.values())} functions**: {counts['SOURCE']} SOURCE, {counts['NATIVE PENDING']} NATIVE PENDING and {counts['PARTIAL']} PARTIAL. These are implementation/evidence categories, not a completion percentage or a claim that all controls passed acceptance.

Two explicit partial qualifications remain: the profile's historical book currency cannot be rebased in place after creation; and Uzbek Cyrillic uses local transliteration without separate professional proofreading. Flat file import handles income/expense/refund rows, while complex linked financial records use the full backup format. Automatic backup reconciles on foreground opening and is not a guaranteed process-dead background job. Those boundaries are visible in the matrix and guides.

## Required next evidence

1. Select the GitHub account/repository, commit this concrete source and run the Android verify/build workflow. Obtain and inspect real APK/AAB artifacts, checksums, merged release manifest and native SQLCipher linkage. The workspace has no Android SDK/adb, so local native compilation was unavailable.
2. Run the emulator correctness workflow, then the physical Android/iOS security, reboot/offline, import/file-provider, crash/restore, accessibility and performance protocol. iOS compilation needs macOS/Xcode and has not run here.
3. Finish dedicated acceptance of source-only controls and review all language/report copy. Close the two partial qualifications or record an explicit agreed scope change; do not silently relabel them complete.
4. Review shipped native dependency licenses/advisories, release resources, action pins and security findings. No independent zero-critical/high-vulnerability certification is claimed.
5. Use the owner's stable signing key for production and retain symbols. App store publication requires a separate release decision after the gates above.

The target repository is the immediate missing choice. Three connected accounts exist: `QobilbekOdilov21`, `sysoneoff`, `sysoneautofill-sudo`; none was chosen arbitrarily. The source archive is reviewable and the workflows are ready for that selected target, but they are not described as successful builds.
'''

for filename, text in [('PERFORMANCE_REPORT.md', performance), ('TEST_REPORT.md', tests),
                       ('FINAL_PRODUCTION_REPORT.md', final)]:
    (ROOT / filename).write_text(text)

summary = {
    'status_date': DATE,
    'release_qualification': 'INCOMPLETE',
    'toolchain': {'flutter': '3.38.5', 'dart': '3.10.4', 'sqlcipher': repo['sqlcipher']},
    'host_tests': {'core_passed': core, 'flutter_passed': flutter,
                   'total_distinct_suite_tests': core + flutter},
    'analyze': 'PASS — No issues found',
    'format': 'PASS — 48 files, 0 changes',
    'feature_inventory': counts,
    'stress_rows': {'drift_repository': repo['transactions'], 'direct_sql': sql['transactions']},
    'offline': offline,
    'workflows': workflows,
    'android_apk_aab': 'NOT RUN',
    'ios_compile': 'NOT RUN',
    'native_device_protocol': 'NOT RUN',
    'repository': 'NOT SELECTED — no remote mutation',
}
(EVIDENCE / 'verification-summary.json').write_text(json.dumps(summary, indent=2) + '\n')
print(json.dumps(summary, indent=2))
