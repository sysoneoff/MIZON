# MIZON architecture

## Actual component boundaries

| Layer | Location | Responsibility |
|---|---|---|
| Presentation | `lib/features/`, `lib/core/widgets/`, `lib/core/theme/` | Screens, editors, charts, local formatting, navigation and explicit confirmations |
| Application and state | `lib/app/`, providers, repository orchestration | Active profile, typed financial commands, lifecycle locking, reconciliation and cache invalidation |
| Pure finance domain | `packages/finance_core/lib/src/` | Money, rational rounding, ledger validation, categorization, parser, budgets, goals, loans, debt, recurrence, analytics and habit/frequency rules |
| Repository | `lib/core/database/repository.dart`, `planning_repository.dart` | Scoped queries, atomic posting, ledger accounts, immutable revisions and derived caches |
| Platform/local services | `lib/core/services/`, `lib/core/security/` | Encryption, OS key storage, biometrics, files, QR decoding, PDF/XLSX, notifications and portable backups |
| Persistence | `MizonDatabase`, `database/migrations/` | Drift custom SQL on an actual SQLCipher connection in a background database isolate |

The current UI groups related managers in `ModulePage`; it is not a separate Flutter package per manager. Drift uses reviewed custom SQL and versioned migrations rather than generated typed table classes. Domain code has no Flutter dependency. Persisted financial effects are constructed through domain journals and repository transactions, rather than widget-local balances.

## Startup

The bootstrap reads/creates a 256-bit OS-protected master key, excludes the iOS application-support directory from automatic backup, opens SQLCipher, initializes currencies and selects an existing local profile. No profile, transaction or financial statistic is seeded in a release installation. With no profile, onboarding is shown. A protected existing profile opens behind its local lock screen.

On a usable foreground session, reconciliation checks due recurring rules, overdue budget periods, local notification schedules and a daily local backup if enabled. Catch-up is retried on foreground entry. The OS can suspend the process; no guarantee of exact background execution is made.

## Posting boundary

A command validates the active profile, account currency, categories, manual FX rate and supported amount range. It constructs a balanced journal, settles historical carrying amounts, inserts a draft transaction and its postings, then transitions the draft to `posted`. SQL triggers independently validate the journal and maintain account balances. Splits, tags, participants, changed-day summaries and audit information are written in the same database transaction. Failure rolls the complete operation back.

`atomic` uses an async Zone to coalesce repository change notifications until a batch commits. A failed import-like batch emits no successful-change signal. Milestone scans are deferred for a batch and evaluated once. This avoids dispatching thousands of intermediate UI queries during an import.

## Source of truth and caches

The immutable ledger plus transaction status is authoritative. `account_balances`, `daily_summaries` and `monthly_summaries` are derived. Integrity verification compares cached balances with the ledger. Rebuild operations reconstruct caches. Ordinary saves refresh only their affected day and month.

Dashboard and analytics retain a bounded set of query futures; settings changes that only alter display formatting do not invalidate finance queries. Financial and planning revisions invalidate them. Transaction lists use keyset pagination and lazy rendering. Charts display a bounded set of points.

## Isolation

Profile-scoped identifiers and composite foreign keys isolate wallets, accounts, categories, members, transactions and their dependent records. A profile switch changes the query scope and active-profile preference. Profiles share one encrypted local database and device master key; this is logical and application-level isolation, not a separate encrypted vault per profile. Profile PIN gates must therefore not be presented as protection against a rooted device or arbitrary code executing inside the process.

## Platform source

Android uses a `FlutterFragmentActivity`, local Keystore-backed storage, native screenshot/recent-preview flags, and local notification boot receivers. iOS supplies Keychain configuration, Face ID usage descriptions, a background privacy overlay and backup-exclusion handling. Native correctness and iOS compilation remain unverified until the supplied platform checks run.
