# Screen architecture

| Route | Main content | Real actions |
|---|---|---|
| `/welcome` | Local onboarding and first wallet | Language/profile/base currency/opening balance; no registration |
| `/` | Balance, wallet strip, real income/expense/flow, budgets, goals, upcoming events, debt/net worth and gated health | Hide balance, change period/custom dates, profile switch, quick entry and manager links |
| `/transactions` | Search, saved/combined filters, keyset list, selection and cancelled records | Open, favorite, bulk cancel/restore, oldest/newest ordering |
| `/add` | Numeric keypad, type, date/time, wallet/category, optional detail | Atomic post, future one-off plan, category/member split, duplicate/limit confirmation |
| `/parser` | Local text input and reviewable drafts | Parse; open each editable draft; explicit save required |
| `/transaction/:id` | Journal details, preserved revisions, attachments/items and audit trail | Edit/copy/template/favorite, cancel/restore, camera/file/QR, item entry |
| `/analytics` | Flow/category charts, income/wallet/largest-expense analysis, essential flags, repeat suggestions, gated trend/health and net worth | Date range, chart variants and links to transactions |
| `/menu` | Feature navigation | Opens the local managers below |
| `/module/wallets` | Typed accounts and real ledger balances | Add/edit/icon/color/member/include/reorder/archive/history |
| `/module/budgets` | Limits, eligible spending, remainder and thresholds | Scoped periods, repeat/rollover, edits and closing history |
| `/module/savings` | Goals and balances | Initial savings, deposit/withdraw transfers, plans and contribution history |
| `/module/debts` | Borrowed/lent principal and counterparties | Create, partial/full principal plus interest, history |
| `/module/credits` | Loans/installment assets | Calculator, schedule, mark payment and principal prepayment |
| `/module/subscriptions` | Prices, due dates and totals by interval/currency | Create/edit/pause, price history and local payment record |
| `/module/recurring` | Rules and pending/failed occurrences | Frequency/interval, bounds, pause/auto mode and confirm pending |
| `/module/calendar` | Month/week/day records and plans | Navigate dates; create transaction/plan; open related manager |
| `/module/categories` | Income/expense hierarchy and archive state | Add/edit/rule/merge/order/history filter |
| `/module/currencies` | Dated manual rates | Add custom currency, add rates and local calculator |
| `/module/profiles` | Independent profile metadata | Create/edit/switch with target-profile PIN gate |
| `/module/members` | Local members, roles, limits and spending | Add/edit; wallets/transactions can be assigned locally |
| `/module/templates` | Reusable stored transaction inputs | Open an editable transaction draft |
| `/module/reminders` | Local reminders | Add/toggle; platform reconciliation |
| `/module/achievements` | Actual milestones, daily check-in and challenges | Create 7/30-day goal challenge; review progress |
| `/module/education` | Six bundled money lessons | Read and retain completed-lesson state |
| `/module/reports` | Date range, report type and PDF/XLSX | Local report generation and explicit file save |
| `/module/import` | CSV/XLSX columns, preview, invalid/duplicate rows and batches | Confirm import; undo batch |
| `/module/export` | Profile's transactions and date/wallet/category filters | CSV/XLSX save |
| `/module/backup` | Password backup/restore, local automatic backup and history | All-protected-profile approval for full-device data operations |
| `/module/security` | Local access, biometrics, lock, privacy and integrity/history | PIN changes, safe settings and checks |
| `/module/settings` | Language/theme/formats/financial periods/accessibility/data management | Actual local preference changes and all-profile guarded erase |
| `/module/help`, `/module/privacy`, `/module/about` | Bundled text and license page | Offline help and local license inspection |

Shared state handling is documented in `UI_UX_GUIDELINES.md`. Host route rendering is not a substitute for running every editor/native integration. Use the feature matrix and device protocol for the remaining acceptance work.
