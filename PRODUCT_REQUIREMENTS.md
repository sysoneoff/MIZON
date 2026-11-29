# MIZON accepted product requirements

Version: 1.0.0. Developer: SysOne. Android primary; iOS platform source. Tagline: Your Money. Your Control.

The supplied request covers 26 modules: local profiles/onboarding; dashboard; wallets; transactions; deterministic text parser; categories; budgets; goals; private debts; loans/installments; subscriptions; recurrence; calendar; manual currencies; deterministic financial insights; statistics; local family/business; import/export; reports; search/filter; encrypted receipts; local reminders; security; local backup/restore; optional education/habits; and local settings/help/privacy.

Forbidden at runtime: AI/model inference or services; external API/bank/SMS/notification-reading/OCR/STT integrations; backend/cloud database/sync; Firebase/Supabase; Google/Apple login; downloaded rates/fonts; ads/telemetry; mandatory subscriptions. Build-time dependency downloads and owner-selected GitHub Actions are separate from runtime application behavior.

Accounting requirements: integer minor units; exact rounding; double entry; profile-isolated foreign keys; atomic journals; immutable revisions; history-rate snapshots; no transfer/savings/principal/opening-balance inflation of ordinary income or expenses; scheduled operations separate from posted balances; rebuildable ledger caches.

Design requirements: original identity informed by the requested finance reference, local fonts/SVGs, premium light/dark/system surfaces, one-hand numeric entry, coherent state/confirmation components, accessible targets and responsive layouts. No initial fake statistics or demo content is allowed in a real install.

Release evidence must include source, native artifacts, tests, migration and financial integrity results, offline/security checks, physical performance measurements, documentation and an honest per-function matrix. Host test evidence cannot replace native tests. The current release gate and the remaining source/qualification gaps are in `FINAL_PRODUCTION_REPORT.md` and `FEATURE_COMPLETION_MATRIX.md`.
