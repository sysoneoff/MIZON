# Database schema

Schema version: **6**. Runtime storage is SQLCipher through Drift, not an unencrypted SQLite fallback. `database/schema.sql` concatenates the reviewed migration sources; application startup applies `schemaMigrations` in order.

## Migration inventory

| Version | Source | Change |
|---|---|---|
| 1 | `001_initial.sql` | Normalized profiles, accounts, ledger, planning, files, caches, audit and settings; balancing/immutability triggers |
| 2 | `002_revision_indexes.sql` | Search/audit indexes and immutable financial revision fields |
| 3 | `003_account_balances.sql` | Rebuildable native/book account balance cache and subscription anchor day |
| 4 | `004_transaction_lookup.sql` | Covering lookup/count/duplicate index |
| 5 | `005_family_and_financing.sql` | Member allocations, installment asset/down payment metadata and budget closing snapshots |
| 6 | `006_exact_money_guards.sql` | Integer/range guards, structured JSON validity and immutable confirmed participant records |

Upgrades run transactionally, update `user_version` only on success and check foreign keys. A version newer than this executable is rejected; the database is not reset. The migration test preserves actual v1 financial records and balances. After a published release, never edit a previously shipped migration; add the next version.

## Integrity model

Every dependent financial record is scoped to a profile. Composite foreign keys prevent using another profile’s wallet/category/member/account. Posted journal entries and financial metadata cannot be edited; revisions create another transaction. A draft-to-posted transition must balance book values and native currency groups. Money fields reject non-integers and values outside the supported minor-unit range.

`account_balances`, `daily_summaries` and `monthly_summaries` are derived, not authoritative. Ordinary saves update changed periods only; explicit cache rebuild derives them from posted ledger entries. Closed budget-period limits/spending are snapshots captured when the period rolls, and are not a second wallet ledger.

## Tables

The following table/column inventory is generated from all six SQL migrations. `not null` is the explicit SQLite flag; primary keys and constraints are also defined in the SQL source.

### `account_balances`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `account_id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `minor` | `INTEGER` | yes | — | `0` |
| `book_minor` | `INTEGER` | yes | — | `0` |

Foreign keys: `account_id` → `accounts.id` (group 0, sequence 0); `profile_id` → `accounts.profile_id` (group 0, sequence 1).

### `accounts`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `kind` | `TEXT` | yes | — | `None` |
| `currency_code` | `TEXT` | yes | — | `None` |
| `system_key` | `TEXT` | — | — | `None` |

Foreign keys: `currency_code` → `currencies.code` (group 0, sequence 0); `profile_id` → `profiles.id` (group 1, sequence 0).

### `achievements`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `achievement_key` | `TEXT` | yes | — | `None` |
| `unlocked_at` | `INTEGER` | yes | — | `None` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `attachments`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | yes | — | `None` |
| `filename` | `TEXT` | yes | — | `None` |
| `mime` | `TEXT` | yes | — | `None` |
| `path` | `TEXT` | yes | — | `None` |
| `size_bytes` | `INTEGER` | yes | — | `None` |
| `sha256` | `TEXT` | yes | — | `None` |
| `created_at` | `INTEGER` | yes | — | `None` |

Foreign keys: `transaction_id` → `transactions.id` (group 0, sequence 0); `profile_id` → `transactions.profile_id` (group 0, sequence 1).

### `audit_logs`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | — | — | `None` |
| `entity_type` | `TEXT` | yes | — | `None` |
| `entity_id` | `TEXT` | yes | — | `None` |
| `action` | `TEXT` | yes | — | `None` |
| `created_at` | `INTEGER` | yes | — | `None` |
| `data_json` | `TEXT` | yes | — | `'{}'` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `backup_history`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `created_at` | `INTEGER` | yes | — | `None` |
| `filename` | `TEXT` | yes | — | `None` |
| `size_bytes` | `INTEGER` | yes | — | `None` |
| `sha256` | `TEXT` | yes | — | `None` |
| `status` | `TEXT` | yes | — | `None` |

### `budget_periods`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `budget_id` | `TEXT` | yes | — | `None` |
| `start_date` | `TEXT` | yes | — | `None` |
| `end_date` | `TEXT` | yes | — | `None` |
| `carry_minor` | `INTEGER` | yes | — | `0` |
| `limit_minor` | `INTEGER` | yes | — | `0` |
| `spent_minor` | `INTEGER` | yes | — | `0` |

Foreign keys: `budget_id` → `budgets.id` (group 0, sequence 0); `profile_id` → `budgets.profile_id` (group 0, sequence 1).

### `budgets`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `limit_minor` | `INTEGER` | yes | — | `None` |
| `category_id` | `TEXT` | — | — | `None` |
| `wallet_id` | `TEXT` | — | — | `None` |
| `member_id` | `TEXT` | — | — | `None` |
| `start_date` | `TEXT` | yes | — | `None` |
| `end_date` | `TEXT` | yes | — | `None` |
| `period` | `TEXT` | yes | — | `None` |
| `rollover` | `INTEGER` | yes | — | `0` |
| `repeating` | `INTEGER` | yes | — | `0` |
| `thresholds` | `TEXT` | yes | — | `'80,90,100'` |
| `archived` | `INTEGER` | yes | — | `0` |

Foreign keys: `member_id` → `profile_members.id` (group 0, sequence 0); `profile_id` → `profile_members.profile_id` (group 0, sequence 1); `wallet_id` → `wallets.id` (group 1, sequence 0); `profile_id` → `wallets.profile_id` (group 1, sequence 1); `category_id` → `categories.id` (group 2, sequence 0); `profile_id` → `categories.profile_id` (group 2, sequence 1); `profile_id` → `profiles.id` (group 3, sequence 0).

### `categories`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `type` | `TEXT` | yes | — | `None` |
| `parent_id` | `TEXT` | — | — | `None` |
| `icon` | `TEXT` | yes | — | `None` |
| `color` | `INTEGER` | yes | — | `None` |
| `essential` | `INTEGER` | yes | — | `0` |
| `archived` | `INTEGER` | yes | — | `0` |
| `sort_order` | `INTEGER` | yes | — | `0` |
| `system_key` | `TEXT` | — | — | `None` |

Foreign keys: `parent_id` → `categories.id` (group 0, sequence 0); `profile_id` → `categories.profile_id` (group 0, sequence 1); `profile_id` → `profiles.id` (group 1, sequence 0).

### `category_rules`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `keyword` | `TEXT` | yes | — | `None` |
| `category_id` | `TEXT` | yes | — | `None` |
| `priority` | `INTEGER` | yes | — | `None` |

Foreign keys: `category_id` → `categories.id` (group 0, sequence 0); `profile_id` → `categories.profile_id` (group 0, sequence 1); `profile_id` → `profiles.id` (group 1, sequence 0).

### `challenges`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `start_date` | `TEXT` | yes | — | `None` |
| `end_date` | `TEXT` | yes | — | `None` |
| `goal_minor` | `INTEGER` | yes | — | `None` |
| `completed` | `INTEGER` | yes | — | `0` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `currencies`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `code` | `TEXT` | yes | 1 | `None` |
| `decimals` | `INTEGER` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |

### `daily_summaries`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `profile_id` | `TEXT` | yes | 1 | `None` |
| `local_date` | `TEXT` | yes | 2 | `None` |
| `income_minor` | `INTEGER` | yes | — | `0` |
| `expense_minor` | `INTEGER` | yes | — | `0` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `debt_payments`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `debt_id` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | yes | — | `None` |
| `principal_minor` | `INTEGER` | yes | — | `None` |
| `interest_minor` | `INTEGER` | yes | — | `None` |
| `paid_date` | `TEXT` | yes | — | `None` |

Foreign keys: `transaction_id` → `transactions.id` (group 0, sequence 0); `profile_id` → `transactions.profile_id` (group 0, sequence 1); `debt_id` → `debts.id` (group 1, sequence 0); `profile_id` → `debts.profile_id` (group 1, sequence 1).

### `debts`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `person` | `TEXT` | yes | — | `None` |
| `contact` | `TEXT` | yes | — | `''` |
| `direction` | `TEXT` | yes | — | `None` |
| `principal_minor` | `INTEGER` | yes | — | `None` |
| `currency_code` | `TEXT` | yes | — | `None` |
| `account_id` | `TEXT` | yes | — | `None` |
| `wallet_id` | `TEXT` | yes | — | `None` |
| `start_date` | `TEXT` | yes | — | `None` |
| `due_date` | `TEXT` | yes | — | `None` |
| `annual_rate` | `TEXT` | yes | — | `'0/1'` |
| `transaction_id` | `TEXT` | yes | — | `None` |

Foreign keys: `transaction_id` → `transactions.id` (group 0, sequence 0); `profile_id` → `transactions.profile_id` (group 0, sequence 1); `wallet_id` → `wallets.id` (group 1, sequence 0); `profile_id` → `wallets.profile_id` (group 1, sequence 1); `account_id` → `accounts.id` (group 2, sequence 0); `profile_id` → `accounts.profile_id` (group 2, sequence 1); `currency_code` → `accounts.currency_code` (group 2, sequence 2); `currency_code` → `currencies.code` (group 3, sequence 0); `profile_id` → `profiles.id` (group 4, sequence 0).

### `exchange_rates`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `from_code` | `TEXT` | yes | — | `None` |
| `to_code` | `TEXT` | yes | — | `None` |
| `ratio` | `TEXT` | yes | — | `None` |
| `rate_date` | `TEXT` | yes | — | `None` |
| `created_at` | `INTEGER` | yes | — | `None` |

Foreign keys: `to_code` → `currencies.code` (group 0, sequence 0); `from_code` → `currencies.code` (group 1, sequence 0); `profile_id` → `profiles.id` (group 2, sequence 0).

### `import_batches`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `filename` | `TEXT` | yes | — | `None` |
| `imported_at` | `INTEGER` | yes | — | `None` |
| `row_count` | `INTEGER` | yes | — | `None` |
| `undone` | `INTEGER` | yes | — | `0` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `ledger_entries`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | yes | — | `None` |
| `account_id` | `TEXT` | yes | — | `None` |
| `currency_code` | `TEXT` | yes | — | `None` |
| `minor` | `INTEGER` | yes | — | `None` |
| `book_minor` | `INTEGER` | yes | — | `None` |
| `rate_snapshot` | `TEXT` | yes | — | `None` |
| `category_id` | `TEXT` | — | — | `None` |

Foreign keys: `category_id` → `categories.id` (group 0, sequence 0); `profile_id` → `categories.profile_id` (group 0, sequence 1); `account_id` → `accounts.id` (group 1, sequence 0); `profile_id` → `accounts.profile_id` (group 1, sequence 1); `currency_code` → `accounts.currency_code` (group 1, sequence 2); `transaction_id` → `transactions.id` (group 2, sequence 0); `profile_id` → `transactions.profile_id` (group 2, sequence 1).

### `loan_schedules`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `loan_id` | `TEXT` | yes | — | `None` |
| `number` | `INTEGER` | yes | — | `None` |
| `due_date` | `TEXT` | yes | — | `None` |
| `principal_minor` | `INTEGER` | yes | — | `None` |
| `interest_minor` | `INTEGER` | yes | — | `None` |
| `fee_minor` | `INTEGER` | yes | — | `0` |
| `transaction_id` | `TEXT` | — | — | `None` |

Foreign keys: `transaction_id` → `transactions.id` (group 0, sequence 0); `profile_id` → `transactions.profile_id` (group 0, sequence 1); `loan_id` → `loans.id` (group 1, sequence 0); `profile_id` → `loans.profile_id` (group 1, sequence 1).

### `loans`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `principal_minor` | `INTEGER` | yes | — | `None` |
| `annual_rate` | `TEXT` | yes | — | `None` |
| `months` | `INTEGER` | yes | — | `None` |
| `method` | `TEXT` | yes | — | `None` |
| `first_due` | `TEXT` | yes | — | `None` |
| `wallet_id` | `TEXT` | yes | — | `None` |
| `account_id` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | yes | — | `None` |
| `monthly_fee` | `INTEGER` | yes | — | `0` |
| `origination` | `TEXT` | yes | — | `'cash'` |
| `purchase_minor` | `INTEGER` | — | — | `None` |
| `down_payment_minor` | `INTEGER` | yes | — | `0` |
| `asset_wallet_id` | `TEXT` | — | — | `None` |

Foreign keys: `transaction_id` → `transactions.id` (group 0, sequence 0); `profile_id` → `transactions.profile_id` (group 0, sequence 1); `account_id` → `accounts.id` (group 1, sequence 0); `profile_id` → `accounts.profile_id` (group 1, sequence 1); `wallet_id` → `wallets.id` (group 2, sequence 0); `profile_id` → `wallets.profile_id` (group 2, sequence 1); `asset_wallet_id` → `wallets.id` (group 3, sequence 0); `profile_id` → `profiles.id` (group 4, sequence 0).

### `monthly_summaries`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `profile_id` | `TEXT` | yes | 1 | `None` |
| `month` | `TEXT` | yes | 2 | `None` |
| `income_minor` | `INTEGER` | yes | — | `0` |
| `expense_minor` | `INTEGER` | yes | — | `0` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `profile_members`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `role` | `TEXT` | yes | — | `'member'` |
| `limit_minor` | `INTEGER` | — | — | `None` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `profiles`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `type` | `TEXT` | yes | — | `None` |
| `base_currency` | `TEXT` | yes | — | `None` |
| `created_at` | `INTEGER` | yes | — | `None` |
| `archived` | `INTEGER` | yes | — | `0` |

### `receipt_items`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `quantity_text` | `TEXT` | yes | — | `'1'` |
| `total_minor` | `INTEGER` | yes | — | `None` |

Foreign keys: `transaction_id` → `transactions.id` (group 0, sequence 0); `profile_id` → `transactions.profile_id` (group 0, sequence 1).

### `recurring_occurrences`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `rule_id` | `TEXT` | yes | — | `None` |
| `due_date` | `TEXT` | yes | — | `None` |
| `status` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | — | — | `None` |

Foreign keys: `transaction_id` → `transactions.id` (group 0, sequence 0); `profile_id` → `transactions.profile_id` (group 0, sequence 1); `rule_id` → `recurring_rules.id` (group 1, sequence 0); `profile_id` → `recurring_rules.profile_id` (group 1, sequence 1).

### `recurring_rules`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `frequency` | `TEXT` | yes | — | `None` |
| `interval` | `INTEGER` | yes | — | `1` |
| `start_date` | `TEXT` | yes | — | `None` |
| `end_date` | `TEXT` | — | — | `None` |
| `auto_post` | `INTEGER` | yes | — | `0` |
| `paused` | `INTEGER` | yes | — | `0` |
| `data_json` | `TEXT` | yes | — | `None` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `reminders`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `title` | `TEXT` | yes | — | `None` |
| `body` | `TEXT` | yes | — | `None` |
| `due_at` | `INTEGER` | yes | — | `None` |
| `source_type` | `TEXT` | yes | — | `'custom'` |
| `source_id` | `TEXT` | — | — | `None` |
| `enabled` | `INTEGER` | yes | — | `1` |
| `notification_id` | `INTEGER` | yes | — | `None` |
| `notified_at` | `INTEGER` | — | — | `None` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `saved_filters`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `data_json` | `TEXT` | yes | — | `None` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `savings_contributions`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `goal_id` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | yes | — | `None` |
| `minor` | `INTEGER` | yes | — | `None` |

Foreign keys: `transaction_id` → `transactions.id` (group 0, sequence 0); `profile_id` → `transactions.profile_id` (group 0, sequence 1); `goal_id` → `savings_goals.id` (group 1, sequence 0); `profile_id` → `savings_goals.profile_id` (group 1, sequence 1).

### `savings_goals`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `target_minor` | `INTEGER` | yes | — | `None` |
| `wallet_id` | `TEXT` | yes | — | `None` |
| `due_date` | `TEXT` | yes | — | `None` |
| `color` | `INTEGER` | yes | — | `None` |
| `emergency` | `INTEGER` | yes | — | `0` |
| `archived` | `INTEGER` | yes | — | `0` |

Foreign keys: `wallet_id` → `wallets.id` (group 0, sequence 0); `profile_id` → `wallets.profile_id` (group 0, sequence 1); `profile_id` → `profiles.id` (group 1, sequence 0).

### `search_history`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `query` | `TEXT` | yes | — | `None` |
| `searched_at` | `INTEGER` | yes | — | `None` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `settings`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `scope` | `TEXT` | yes | 1 | `None` |
| `key` | `TEXT` | yes | 2 | `None` |
| `value` | `TEXT` | yes | — | `None` |

### `subscription_prices`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `subscription_id` | `TEXT` | yes | — | `None` |
| `amount_minor` | `INTEGER` | yes | — | `None` |
| `changed_at` | `INTEGER` | yes | — | `None` |

Foreign keys: `subscription_id` → `subscriptions.id` (group 0, sequence 0); `profile_id` → `subscriptions.profile_id` (group 0, sequence 1).

### `subscriptions`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `amount_minor` | `INTEGER` | yes | — | `None` |
| `wallet_id` | `TEXT` | yes | — | `None` |
| `category_id` | `TEXT` | yes | — | `None` |
| `frequency` | `TEXT` | yes | — | `None` |
| `next_date` | `TEXT` | yes | — | `None` |
| `active` | `INTEGER` | yes | — | `1` |
| `anchor_day` | `INTEGER` | yes | — | `1` |

Foreign keys: `category_id` → `categories.id` (group 0, sequence 0); `profile_id` → `categories.profile_id` (group 0, sequence 1); `wallet_id` → `wallets.id` (group 1, sequence 0); `profile_id` → `wallets.profile_id` (group 1, sequence 1); `profile_id` → `profiles.id` (group 2, sequence 0).

### `tags`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `transaction_participants`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | yes | — | `None` |
| `member_id` | `TEXT` | yes | — | `None` |
| `minor` | `INTEGER` | yes | — | `None` |
| `book_minor` | `INTEGER` | yes | — | `None` |

Foreign keys: `member_id` → `profile_members.id` (group 0, sequence 0); `profile_id` → `profile_members.profile_id` (group 0, sequence 1); `transaction_id` → `transactions.id` (group 1, sequence 0); `profile_id` → `transactions.profile_id` (group 1, sequence 1).

### `transaction_splits`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | yes | — | `None` |
| `category_id` | `TEXT` | yes | — | `None` |
| `minor` | `INTEGER` | yes | — | `None` |

Foreign keys: `category_id` → `categories.id` (group 0, sequence 0); `profile_id` → `categories.profile_id` (group 0, sequence 1); `transaction_id` → `transactions.id` (group 1, sequence 0); `profile_id` → `transactions.profile_id` (group 1, sequence 1).

### `transaction_tags`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `profile_id` | `TEXT` | yes | — | `None` |
| `transaction_id` | `TEXT` | yes | 1 | `None` |
| `tag_id` | `TEXT` | yes | 2 | `None` |

Foreign keys: `tag_id` → `tags.id` (group 0, sequence 0); `profile_id` → `tags.profile_id` (group 0, sequence 1); `transaction_id` → `transactions.id` (group 1, sequence 0); `profile_id` → `transactions.profile_id` (group 1, sequence 1).

### `transaction_templates`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `data_json` | `TEXT` | yes | — | `None` |
| `favorite` | `INTEGER` | yes | — | `0` |

Foreign keys: `profile_id` → `profiles.id` (group 0, sequence 0).

### `transactions`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `kind` | `TEXT` | yes | — | `None` |
| `status` | `TEXT` | yes | — | `'draft'` |
| `title` | `TEXT` | yes | — | `None` |
| `note` | `TEXT` | yes | — | `''` |
| `happened_at` | `INTEGER` | yes | — | `None` |
| `local_date` | `TEXT` | yes | — | `None` |
| `created_at` | `INTEGER` | yes | — | `None` |
| `member_id` | `TEXT` | — | — | `None` |
| `replaces_id` | `TEXT` | — | — | `None` |
| `import_batch_id` | `TEXT` | — | — | `None` |
| `occurrence_id` | `TEXT` | — | — | `None` |
| `favorite` | `INTEGER` | yes | — | `0` |
| `metadata_json` | `TEXT` | yes | — | `'{}'` |

Foreign keys: `import_batch_id` → `import_batches.id` (group 0, sequence 0); `profile_id` → `import_batches.profile_id` (group 0, sequence 1); `replaces_id` → `transactions.id` (group 1, sequence 0); `profile_id` → `transactions.profile_id` (group 1, sequence 1); `member_id` → `profile_members.id` (group 2, sequence 0); `profile_id` → `profile_members.profile_id` (group 2, sequence 1); `profile_id` → `profiles.id` (group 3, sequence 0).

### `wallets`

| Column | Type | Not null | Primary key | Default |
|---|---|---|---|---|
| `id` | `TEXT` | yes | 1 | `None` |
| `profile_id` | `TEXT` | yes | — | `None` |
| `account_id` | `TEXT` | yes | — | `None` |
| `currency_code` | `TEXT` | yes | — | `None` |
| `name` | `TEXT` | yes | — | `None` |
| `type` | `TEXT` | yes | — | `None` |
| `color` | `INTEGER` | yes | — | `None` |
| `icon` | `TEXT` | yes | — | `'wallet'` |
| `sort_order` | `INTEGER` | yes | — | `0` |
| `archived` | `INTEGER` | yes | — | `0` |
| `included` | `INTEGER` | yes | — | `1` |
| `member_id` | `TEXT` | — | — | `None` |

Foreign keys: `member_id` → `profile_members.id` (group 0, sequence 0); `profile_id` → `profile_members.profile_id` (group 0, sequence 1); `account_id` → `accounts.id` (group 1, sequence 0); `profile_id` → `accounts.profile_id` (group 1, sequence 1); `currency_code` → `accounts.currency_code` (group 1, sequence 2); `currency_code` → `currencies.code` (group 2, sequence 0); `profile_id` → `profiles.id` (group 3, sequence 0).

## Explicit indexes

| Index | Table | SQL |
|---|---|---|
| `audit_history` | `audit_logs` | `CREATE INDEX audit_history ON audit_logs(profile_id,entity_type,entity_id,created_at DESC)` |
| `entry_account` | `ledger_entries` | `CREATE INDEX entry_account ON ledger_entries(account_id,transaction_id)` |
| `entry_category` | `ledger_entries` | `CREATE INDEX entry_category ON ledger_entries(profile_id,category_id,transaction_id)` |
| `entry_tx` | `ledger_entries` | `CREATE INDEX entry_tx ON ledger_entries(transaction_id)` |
| `participant_member` | `transaction_participants` | `CREATE INDEX participant_member ON transaction_participants(profile_id,member_id,transaction_id)` |
| `rate_lookup` | `exchange_rates` | `CREATE INDEX rate_lookup ON exchange_rates(profile_id,from_code,to_code,rate_date DESC)` |
| `reminder_due` | `reminders` | `CREATE INDEX reminder_due ON reminders(enabled,due_at)` |
| `rule_dates` | `recurring_occurrences` | `CREATE INDEX rule_dates ON recurring_occurrences(profile_id,status,due_date)` |
| `tx_duplicate_and_count` | `transactions` | `CREATE INDEX tx_duplicate_and_count ON transactions(profile_id,status,kind,title COLLATE NOCASE,local_date)` |
| `tx_import` | `transactions` | `CREATE INDEX tx_import ON transactions(import_batch_id,status)` |
| `tx_profile_date` | `transactions` | `CREATE INDEX tx_profile_date ON transactions(profile_id,status,happened_at DESC,id DESC)` |
| `tx_profile_local` | `transactions` | `CREATE INDEX tx_profile_local ON transactions(profile_id,status,local_date)` |
| `tx_title_search` | `transactions` | `CREATE INDEX tx_title_search ON transactions(profile_id,title COLLATE NOCASE)` |

## Runtime details

Tables: **41**. Triggers: **63**. Full CHECK/UNIQUE/trigger definitions are in the migration SQL and `database/schema.sql`.

Connections enable foreign keys, WAL, synchronous FULL, secure deletion, in-memory temp storage and a busy timeout. A background database isolate owns native I/O. The release source does not ship database content, keys or a prepopulated finance file.

Free-text query terms are bound parameters with LIKE escaping; dynamic table/column identifiers are restricted to reviewed names. Cursor pages order by timestamp and stable ID. Attachments are encrypted files referenced by scoped metadata rather than unencrypted database blobs.

JSON-backed settings include display preferences, deterministic category merge mappings, education progress and daily check-ins. Sensitive master keys/PIN verifiers and automatic-backup credentials stay in OS secure storage. No remote identifier, bank credential or telemetry table is present.
