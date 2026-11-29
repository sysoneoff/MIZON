-- 001_initial.sql
CREATE TABLE profiles (
 id TEXT PRIMARY KEY NOT NULL, name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 100),
 type TEXT NOT NULL CHECK(type IN ('personal','family','business')), base_currency TEXT NOT NULL,
 created_at INTEGER NOT NULL, archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1))
);
-- @statement
CREATE TABLE currencies (code TEXT PRIMARY KEY NOT NULL CHECK(length(code) BETWEEN 3 AND 8), decimals INTEGER NOT NULL CHECK(decimals BETWEEN 0 AND 6), name TEXT NOT NULL);
-- @statement
CREATE TABLE profile_members (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL CHECK(length(name)>0), role TEXT NOT NULL DEFAULT 'member' CHECK(role IN ('owner','member','child')),
 limit_minor INTEGER CHECK(limit_minor>=0), UNIQUE(id,profile_id));
-- @statement
CREATE TABLE accounts (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, kind TEXT NOT NULL CHECK(kind IN ('asset','liability','equity','income','expense')),
 currency_code TEXT NOT NULL REFERENCES currencies(code), system_key TEXT, UNIQUE(id,profile_id), UNIQUE(id,profile_id,currency_code), UNIQUE(profile_id,system_key,currency_code));
-- @statement
CREATE TABLE wallets (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 account_id TEXT NOT NULL UNIQUE, currency_code TEXT NOT NULL REFERENCES currencies(code), name TEXT NOT NULL CHECK(length(name)>0),
 type TEXT NOT NULL CHECK(type IN ('cash','card','virtual','savings')), color INTEGER NOT NULL, icon TEXT NOT NULL DEFAULT 'wallet',
 sort_order INTEGER NOT NULL DEFAULT 0, archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)),
 included INTEGER NOT NULL DEFAULT 1 CHECK(included IN (0,1)), member_id TEXT, UNIQUE(id,profile_id),
 FOREIGN KEY(account_id,profile_id,currency_code) REFERENCES accounts(id,profile_id,currency_code),
 FOREIGN KEY(member_id,profile_id) REFERENCES profile_members(id,profile_id));
-- @statement
CREATE TABLE exchange_rates (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 from_code TEXT NOT NULL REFERENCES currencies(code), to_code TEXT NOT NULL REFERENCES currencies(code), ratio TEXT NOT NULL,
 rate_date TEXT NOT NULL CHECK(length(rate_date)=10), created_at INTEGER NOT NULL, CHECK(from_code<>to_code),
 UNIQUE(profile_id,from_code,to_code,rate_date));
-- @statement
CREATE TABLE categories (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, type TEXT NOT NULL CHECK(type IN ('income','expense')), parent_id TEXT,
 icon TEXT NOT NULL, color INTEGER NOT NULL, essential INTEGER NOT NULL DEFAULT 0 CHECK(essential IN (0,1)),
 archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)), sort_order INTEGER NOT NULL DEFAULT 0,
 system_key TEXT, UNIQUE(id,profile_id), UNIQUE(profile_id,system_key), CHECK(parent_id IS NULL OR parent_id<>id),
 FOREIGN KEY(parent_id,profile_id) REFERENCES categories(id,profile_id));
-- @statement
CREATE TABLE category_rules (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 keyword TEXT NOT NULL CHECK(length(keyword)>0), category_id TEXT NOT NULL, priority INTEGER NOT NULL CHECK(priority IN (0,1)),
 UNIQUE(profile_id,keyword,priority), FOREIGN KEY(category_id,profile_id) REFERENCES categories(id,profile_id));
-- @statement
CREATE TABLE transactions (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 kind TEXT NOT NULL CHECK(kind IN ('opening','income','expense','transfer','adjustment','refund','saving','borrow','lend','debtPayment','loanPayment')),
 status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','posted','void','superseded')),
 title TEXT NOT NULL CHECK(length(title) BETWEEN 1 AND 500), note TEXT NOT NULL DEFAULT '',
 happened_at INTEGER NOT NULL, local_date TEXT NOT NULL CHECK(length(local_date)=10), created_at INTEGER NOT NULL,
 member_id TEXT, replaces_id TEXT, import_batch_id TEXT, occurrence_id TEXT,
 favorite INTEGER NOT NULL DEFAULT 0 CHECK(favorite IN (0,1)), metadata_json TEXT NOT NULL DEFAULT '{}',
 UNIQUE(id,profile_id), UNIQUE(profile_id,occurrence_id),
 FOREIGN KEY(member_id,profile_id) REFERENCES profile_members(id,profile_id),
 FOREIGN KEY(replaces_id,profile_id) REFERENCES transactions(id,profile_id),
 FOREIGN KEY(import_batch_id,profile_id) REFERENCES import_batches(id,profile_id));
-- @statement
CREATE TABLE ledger_entries (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, transaction_id TEXT NOT NULL,
 account_id TEXT NOT NULL, currency_code TEXT NOT NULL, minor INTEGER NOT NULL CHECK(abs(minor)<=9000000000000000),
 book_minor INTEGER NOT NULL CHECK(abs(book_minor)<=9000000000000000), rate_snapshot TEXT NOT NULL,
 category_id TEXT, CHECK(minor<>0 OR book_minor<>0), CHECK(minor=0 OR book_minor=0 OR ((minor>0)=(book_minor>0))),
 FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id) ON DELETE CASCADE,
 FOREIGN KEY(account_id,profile_id,currency_code) REFERENCES accounts(id,profile_id,currency_code),
 FOREIGN KEY(category_id,profile_id) REFERENCES categories(id,profile_id));
-- @statement
CREATE TABLE transaction_splits (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, transaction_id TEXT NOT NULL,
 category_id TEXT NOT NULL, minor INTEGER NOT NULL CHECK(minor>0),
 FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id) ON DELETE CASCADE,
 FOREIGN KEY(category_id,profile_id) REFERENCES categories(id,profile_id));
-- @statement
CREATE TABLE tags (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, UNIQUE(profile_id,name), UNIQUE(id,profile_id));
-- @statement
CREATE TABLE transaction_tags (profile_id TEXT NOT NULL, transaction_id TEXT NOT NULL, tag_id TEXT NOT NULL,
 PRIMARY KEY(transaction_id,tag_id), FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id) ON DELETE CASCADE,
 FOREIGN KEY(tag_id,profile_id) REFERENCES tags(id,profile_id));
-- @statement
CREATE TABLE transaction_templates (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, data_json TEXT NOT NULL, favorite INTEGER NOT NULL DEFAULT 0 CHECK(favorite IN (0,1)), UNIQUE(id,profile_id));
-- @statement
CREATE TABLE budgets (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, limit_minor INTEGER NOT NULL CHECK(limit_minor>0), category_id TEXT, wallet_id TEXT, member_id TEXT,
 start_date TEXT NOT NULL, end_date TEXT NOT NULL, period TEXT NOT NULL CHECK(period IN ('daily','weekly','monthly','yearly','custom')),
 rollover INTEGER NOT NULL DEFAULT 0 CHECK(rollover IN (0,1)), repeating INTEGER NOT NULL DEFAULT 0 CHECK(repeating IN (0,1)),
 thresholds TEXT NOT NULL DEFAULT '80,90,100', archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)),
 CHECK(end_date>=start_date), UNIQUE(id,profile_id), FOREIGN KEY(category_id,profile_id) REFERENCES categories(id,profile_id),
 FOREIGN KEY(wallet_id,profile_id) REFERENCES wallets(id,profile_id), FOREIGN KEY(member_id,profile_id) REFERENCES profile_members(id,profile_id));
-- @statement
CREATE TABLE budget_periods (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, budget_id TEXT NOT NULL,
 start_date TEXT NOT NULL, end_date TEXT NOT NULL, carry_minor INTEGER NOT NULL DEFAULT 0 CHECK(carry_minor>=0),
 UNIQUE(budget_id,start_date), FOREIGN KEY(budget_id,profile_id) REFERENCES budgets(id,profile_id) ON DELETE CASCADE);
-- @statement
CREATE TABLE savings_goals (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, target_minor INTEGER NOT NULL CHECK(target_minor>0), wallet_id TEXT NOT NULL,
 due_date TEXT NOT NULL, color INTEGER NOT NULL, emergency INTEGER NOT NULL DEFAULT 0 CHECK(emergency IN (0,1)),
 archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)), UNIQUE(id,profile_id),
 FOREIGN KEY(wallet_id,profile_id) REFERENCES wallets(id,profile_id));
-- @statement
CREATE TABLE savings_contributions (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, goal_id TEXT NOT NULL,
 transaction_id TEXT NOT NULL UNIQUE, minor INTEGER NOT NULL CHECK(minor<>0),
 FOREIGN KEY(goal_id,profile_id) REFERENCES savings_goals(id,profile_id), FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id));
-- @statement
CREATE TABLE debts (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, person TEXT NOT NULL, contact TEXT NOT NULL DEFAULT '', direction TEXT NOT NULL CHECK(direction IN ('borrow','lend')),
 principal_minor INTEGER NOT NULL CHECK(principal_minor>0), currency_code TEXT NOT NULL REFERENCES currencies(code),
 account_id TEXT NOT NULL, wallet_id TEXT NOT NULL, start_date TEXT NOT NULL, due_date TEXT NOT NULL, annual_rate TEXT NOT NULL DEFAULT '0/1',
 transaction_id TEXT NOT NULL, UNIQUE(id,profile_id), FOREIGN KEY(account_id,profile_id,currency_code) REFERENCES accounts(id,profile_id,currency_code),
 FOREIGN KEY(wallet_id,profile_id) REFERENCES wallets(id,profile_id), FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id));
-- @statement
CREATE TABLE debt_payments (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, debt_id TEXT NOT NULL,
 transaction_id TEXT NOT NULL UNIQUE, principal_minor INTEGER NOT NULL CHECK(principal_minor>=0), interest_minor INTEGER NOT NULL CHECK(interest_minor>=0),
 paid_date TEXT NOT NULL, CHECK(principal_minor+interest_minor>0),
 FOREIGN KEY(debt_id,profile_id) REFERENCES debts(id,profile_id), FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id));
-- @statement
CREATE TABLE loans (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, principal_minor INTEGER NOT NULL CHECK(principal_minor>0), annual_rate TEXT NOT NULL,
 months INTEGER NOT NULL CHECK(months BETWEEN 1 AND 600), method TEXT NOT NULL CHECK(method IN ('annuity','differentiated')),
 first_due TEXT NOT NULL, wallet_id TEXT NOT NULL, account_id TEXT NOT NULL, transaction_id TEXT NOT NULL,
 monthly_fee INTEGER NOT NULL DEFAULT 0 CHECK(monthly_fee>=0), UNIQUE(id,profile_id),
 FOREIGN KEY(wallet_id,profile_id) REFERENCES wallets(id,profile_id), FOREIGN KEY(account_id,profile_id) REFERENCES accounts(id,profile_id),
 FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id));
-- @statement
CREATE TABLE loan_schedules (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, loan_id TEXT NOT NULL,
 number INTEGER NOT NULL CHECK(number>0), due_date TEXT NOT NULL, principal_minor INTEGER NOT NULL CHECK(principal_minor>=0),
 interest_minor INTEGER NOT NULL CHECK(interest_minor>=0), fee_minor INTEGER NOT NULL DEFAULT 0 CHECK(fee_minor>=0),
 transaction_id TEXT UNIQUE, UNIQUE(loan_id,number), FOREIGN KEY(loan_id,profile_id) REFERENCES loans(id,profile_id),
 FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id));
-- @statement
CREATE TABLE subscriptions (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, amount_minor INTEGER NOT NULL CHECK(amount_minor>0), wallet_id TEXT NOT NULL, category_id TEXT NOT NULL,
 frequency TEXT NOT NULL CHECK(frequency IN ('weekly','monthly','yearly')), next_date TEXT NOT NULL,
 active INTEGER NOT NULL DEFAULT 1 CHECK(active IN (0,1)), UNIQUE(id,profile_id),
 FOREIGN KEY(wallet_id,profile_id) REFERENCES wallets(id,profile_id), FOREIGN KEY(category_id,profile_id) REFERENCES categories(id,profile_id));
-- @statement
CREATE TABLE subscription_prices (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, subscription_id TEXT NOT NULL,
 amount_minor INTEGER NOT NULL CHECK(amount_minor>0), changed_at INTEGER NOT NULL,
 FOREIGN KEY(subscription_id,profile_id) REFERENCES subscriptions(id,profile_id));
-- @statement
CREATE TABLE recurring_rules (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, frequency TEXT NOT NULL CHECK(frequency IN ('daily','weekly','monthly','yearly')),
 interval INTEGER NOT NULL DEFAULT 1 CHECK(interval BETWEEN 1 AND 366), start_date TEXT NOT NULL, end_date TEXT,
 auto_post INTEGER NOT NULL DEFAULT 0 CHECK(auto_post IN (0,1)), paused INTEGER NOT NULL DEFAULT 0 CHECK(paused IN (0,1)),
 data_json TEXT NOT NULL, UNIQUE(id,profile_id), CHECK(end_date IS NULL OR end_date>=start_date));
-- @statement
CREATE TABLE recurring_occurrences (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, rule_id TEXT NOT NULL,
 due_date TEXT NOT NULL, status TEXT NOT NULL CHECK(status IN ('pending','posted','skipped','failed')),
 transaction_id TEXT UNIQUE, UNIQUE(rule_id,due_date), FOREIGN KEY(rule_id,profile_id) REFERENCES recurring_rules(id,profile_id),
 FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id));
-- @statement
CREATE TABLE reminders (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 title TEXT NOT NULL, body TEXT NOT NULL, due_at INTEGER NOT NULL, source_type TEXT NOT NULL DEFAULT 'custom',
 source_id TEXT, enabled INTEGER NOT NULL DEFAULT 1 CHECK(enabled IN (0,1)), notification_id INTEGER NOT NULL UNIQUE,
 notified_at INTEGER, UNIQUE(profile_id,source_type,source_id,due_at));
-- @statement
CREATE TABLE attachments (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, transaction_id TEXT NOT NULL,
 filename TEXT NOT NULL, mime TEXT NOT NULL, path TEXT NOT NULL UNIQUE, size_bytes INTEGER NOT NULL CHECK(size_bytes BETWEEN 1 AND 20971520),
 sha256 TEXT NOT NULL, created_at INTEGER NOT NULL,
 FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id));
-- @statement
CREATE TABLE receipt_items (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, transaction_id TEXT NOT NULL,
 name TEXT NOT NULL, quantity_text TEXT NOT NULL DEFAULT '1', total_minor INTEGER NOT NULL CHECK(total_minor>=0),
 FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id));
-- @statement
CREATE TABLE daily_summaries (profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 local_date TEXT NOT NULL, income_minor INTEGER NOT NULL DEFAULT 0, expense_minor INTEGER NOT NULL DEFAULT 0,
 PRIMARY KEY(profile_id,local_date));
-- @statement
CREATE TABLE monthly_summaries (profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 month TEXT NOT NULL, income_minor INTEGER NOT NULL DEFAULT 0, expense_minor INTEGER NOT NULL DEFAULT 0,
 PRIMARY KEY(profile_id,month));
-- @statement
CREATE TABLE achievements (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 achievement_key TEXT NOT NULL, unlocked_at INTEGER NOT NULL, UNIQUE(profile_id,achievement_key));
-- @statement
CREATE TABLE challenges (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 name TEXT NOT NULL, start_date TEXT NOT NULL, end_date TEXT NOT NULL, goal_minor INTEGER NOT NULL CHECK(goal_minor>=0),
 completed INTEGER NOT NULL DEFAULT 0 CHECK(completed IN (0,1)), CHECK(end_date>=start_date));
-- @statement
CREATE TABLE import_batches (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 filename TEXT NOT NULL, imported_at INTEGER NOT NULL, row_count INTEGER NOT NULL CHECK(row_count>=0),
 undone INTEGER NOT NULL DEFAULT 0 CHECK(undone IN (0,1)), UNIQUE(id,profile_id));
-- @statement
CREATE TABLE audit_logs (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT REFERENCES profiles(id) ON DELETE CASCADE,
 entity_type TEXT NOT NULL, entity_id TEXT NOT NULL, action TEXT NOT NULL, created_at INTEGER NOT NULL, data_json TEXT NOT NULL DEFAULT '{}');
-- @statement
CREATE TABLE settings (scope TEXT NOT NULL, key TEXT NOT NULL, value TEXT NOT NULL, PRIMARY KEY(scope,key));
-- @statement
CREATE TABLE saved_filters (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, name TEXT NOT NULL, data_json TEXT NOT NULL);
-- @statement
CREATE TABLE search_history (id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, query TEXT NOT NULL, searched_at INTEGER NOT NULL);
-- @statement
CREATE TABLE backup_history (id TEXT PRIMARY KEY NOT NULL, created_at INTEGER NOT NULL, filename TEXT NOT NULL, size_bytes INTEGER NOT NULL, sha256 TEXT NOT NULL, status TEXT NOT NULL);
-- @statement
CREATE INDEX tx_profile_date ON transactions(profile_id,status,happened_at DESC,id DESC);
-- @statement
CREATE INDEX tx_profile_local ON transactions(profile_id,status,local_date);
-- @statement
CREATE INDEX tx_import ON transactions(import_batch_id,status);
-- @statement
CREATE INDEX entry_tx ON ledger_entries(transaction_id);
-- @statement
CREATE INDEX entry_account ON ledger_entries(account_id,transaction_id);
-- @statement
CREATE INDEX entry_category ON ledger_entries(profile_id,category_id,transaction_id);
-- @statement
CREATE INDEX rule_dates ON recurring_occurrences(profile_id,status,due_date);
-- @statement
CREATE INDEX reminder_due ON reminders(enabled,due_at);
-- @statement
CREATE INDEX rate_lookup ON exchange_rates(profile_id,from_code,to_code,rate_date DESC);
-- @statement
CREATE TRIGGER validate_journal BEFORE UPDATE OF status ON transactions
 WHEN NEW.status='posted' AND OLD.status<>'posted'
 BEGIN
 SELECT CASE WHEN (SELECT count(*) FROM ledger_entries WHERE transaction_id=NEW.id)<2 THEN RAISE(ABORT,'journal needs two postings') END;
 SELECT CASE WHEN (SELECT coalesce(sum(book_minor),0) FROM ledger_entries WHERE transaction_id=NEW.id)<>0 THEN RAISE(ABORT,'unbalanced book journal') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM ledger_entries WHERE transaction_id=NEW.id GROUP BY currency_code HAVING sum(minor)<>0) THEN RAISE(ABORT,'unbalanced currency journal') END;
 END;
-- @statement
CREATE TRIGGER no_direct_post BEFORE INSERT ON transactions WHEN NEW.status<>'draft'
 BEGIN SELECT RAISE(ABORT,'post a draft atomically'); END;
-- @statement
CREATE TRIGGER entry_insert_guard BEFORE INSERT ON ledger_entries WHEN (SELECT status FROM transactions WHERE id=NEW.transaction_id)<>'draft'
 BEGIN SELECT RAISE(ABORT,'immutable journal'); END;
-- @statement
CREATE TRIGGER entry_update_guard BEFORE UPDATE ON ledger_entries WHEN (SELECT status FROM transactions WHERE id=OLD.transaction_id)<>'draft'
 BEGIN SELECT RAISE(ABORT,'immutable journal'); END;
-- @statement
CREATE TRIGGER entry_delete_guard BEFORE DELETE ON ledger_entries WHEN (SELECT status FROM transactions WHERE id=OLD.transaction_id)<>'draft'
 BEGIN SELECT RAISE(ABORT,'immutable journal'); END;
-- @statement
CREATE TRIGGER no_posted_delete BEFORE DELETE ON transactions WHEN OLD.status<>'draft'
 BEGIN SELECT RAISE(ABORT,'use cancellation'); END;
-- @statement
CREATE TRIGGER no_draft_revert BEFORE UPDATE OF status ON transactions WHEN OLD.status<>'draft' AND NEW.status='draft'
 BEGIN SELECT RAISE(ABORT,'use a new revision'); END;


-- 002_revision_indexes.sql
CREATE INDEX tx_title_search ON transactions(profile_id,title COLLATE NOCASE);
-- @statement
CREATE INDEX audit_history ON audit_logs(profile_id,entity_type,entity_id,created_at DESC);
-- @statement
CREATE TRIGGER protect_posted_fields BEFORE UPDATE OF profile_id,kind,happened_at,local_date,replaces_id,import_batch_id,occurrence_id ON transactions
 WHEN OLD.status<>'draft'
 BEGIN SELECT RAISE(ABORT,'financial fields are immutable; create a revision'); END;


-- 003_account_balances.sql
CREATE TABLE account_balances (
 account_id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL,
 minor INTEGER NOT NULL DEFAULT 0 CHECK(abs(minor)<=9000000000000000),
 book_minor INTEGER NOT NULL DEFAULT 0 CHECK(abs(book_minor)<=9000000000000000),
 FOREIGN KEY(account_id,profile_id) REFERENCES accounts(id,profile_id) ON DELETE CASCADE
);
-- @statement
INSERT INTO account_balances(account_id,profile_id,minor,book_minor)
 SELECT a.id,a.profile_id,coalesce(sum(CASE WHEN t.status='posted' THEN e.minor ELSE 0 END),0),
 coalesce(sum(CASE WHEN t.status='posted' THEN e.book_minor ELSE 0 END),0)
 FROM accounts a LEFT JOIN ledger_entries e ON e.account_id=a.id LEFT JOIN transactions t ON t.id=e.transaction_id GROUP BY a.id;
-- @statement
CREATE TRIGGER initialize_account_balance AFTER INSERT ON accounts
 BEGIN INSERT INTO account_balances(account_id,profile_id) VALUES(NEW.id,NEW.profile_id); END;
-- @statement
CREATE TRIGGER account_balance_transition AFTER UPDATE OF status ON transactions
 WHEN (NEW.status='posted')<>(OLD.status='posted')
 BEGIN
 UPDATE account_balances SET
 minor=minor+((NEW.status='posted')-(OLD.status='posted'))*(SELECT coalesce(sum(e.minor),0) FROM ledger_entries e WHERE e.transaction_id=NEW.id AND e.account_id=account_balances.account_id),
 book_minor=book_minor+((NEW.status='posted')-(OLD.status='posted'))*(SELECT coalesce(sum(e.book_minor),0) FROM ledger_entries e WHERE e.transaction_id=NEW.id AND e.account_id=account_balances.account_id)
 WHERE account_id IN (SELECT account_id FROM ledger_entries WHERE transaction_id=NEW.id);
 END;
-- @statement
ALTER TABLE subscriptions ADD COLUMN anchor_day INTEGER NOT NULL DEFAULT 1 CHECK(anchor_day BETWEEN 1 AND 31);
-- @statement
UPDATE subscriptions SET anchor_day=CAST(substr(next_date,9,2) AS INTEGER);


-- 004_transaction_lookup.sql
CREATE INDEX tx_duplicate_and_count ON transactions(profile_id,status,kind,title COLLATE NOCASE,local_date);


-- 005_family_and_financing.sql
CREATE TABLE transaction_participants (
 id TEXT PRIMARY KEY NOT NULL, profile_id TEXT NOT NULL, transaction_id TEXT NOT NULL,
 member_id TEXT NOT NULL, minor INTEGER NOT NULL CHECK(minor>0 AND minor<=9000000000000000),
 book_minor INTEGER NOT NULL CHECK(abs(book_minor)<=9000000000000000),
 UNIQUE(transaction_id,member_id), FOREIGN KEY(transaction_id,profile_id) REFERENCES transactions(id,profile_id),
 FOREIGN KEY(member_id,profile_id) REFERENCES profile_members(id,profile_id)
);
-- @statement
CREATE INDEX participant_member ON transaction_participants(profile_id,member_id,transaction_id);
-- @statement
ALTER TABLE loans ADD COLUMN origination TEXT NOT NULL DEFAULT 'cash' CHECK(origination IN ('cash','installment'));
-- @statement
ALTER TABLE loans ADD COLUMN purchase_minor INTEGER CHECK(purchase_minor>0 AND purchase_minor<=9000000000000000);
-- @statement
ALTER TABLE loans ADD COLUMN down_payment_minor INTEGER NOT NULL DEFAULT 0 CHECK(down_payment_minor>=0);
-- @statement
ALTER TABLE loans ADD COLUMN asset_wallet_id TEXT REFERENCES wallets(id);
-- @statement
CREATE TRIGGER loan_asset_profile BEFORE INSERT ON loans WHEN NEW.asset_wallet_id IS NOT NULL
 BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM wallets WHERE id=NEW.asset_wallet_id AND profile_id=NEW.profile_id) THEN RAISE(ABORT,'asset profile mismatch') END; END;
-- @statement
ALTER TABLE budget_periods ADD COLUMN limit_minor INTEGER NOT NULL DEFAULT 0 CHECK(limit_minor>=0);
-- @statement
ALTER TABLE budget_periods ADD COLUMN spent_minor INTEGER NOT NULL DEFAULT 0 CHECK(spent_minor>=0);
-- @statement
CREATE TRIGGER protect_posted_metadata BEFORE UPDATE OF title,note,member_id,metadata_json ON transactions WHEN OLD.status<>'draft'
 BEGIN SELECT RAISE(ABORT,'create an audited transaction revision'); END;


-- 006_exact_money_guards.sql
-- Enforce integer money even for malformed external backup rows.
CREATE TRIGGER integer_money_profile_members_insert BEFORE INSERT ON profile_members WHEN (NEW.limit_minor IS NOT NULL AND (typeof(NEW.limit_minor)<>'integer' OR NEW.limit_minor>9000000000000000 OR NEW.limit_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_profile_members_update BEFORE UPDATE ON profile_members WHEN (NEW.limit_minor IS NOT NULL AND (typeof(NEW.limit_minor)<>'integer' OR NEW.limit_minor>9000000000000000 OR NEW.limit_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER valid_json_transactions_metadata_json_insert BEFORE INSERT ON transactions WHEN NOT json_valid(NEW.metadata_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER valid_json_transactions_metadata_json_update BEFORE UPDATE ON transactions WHEN NOT json_valid(NEW.metadata_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER integer_money_ledger_entries_insert BEFORE INSERT ON ledger_entries WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000)) OR (NEW.book_minor IS NOT NULL AND (typeof(NEW.book_minor)<>'integer' OR NEW.book_minor>9000000000000000 OR NEW.book_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_ledger_entries_update BEFORE UPDATE ON ledger_entries WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000)) OR (NEW.book_minor IS NOT NULL AND (typeof(NEW.book_minor)<>'integer' OR NEW.book_minor>9000000000000000 OR NEW.book_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_transaction_splits_insert BEFORE INSERT ON transaction_splits WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_transaction_splits_update BEFORE UPDATE ON transaction_splits WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER valid_json_transaction_templates_data_json_insert BEFORE INSERT ON transaction_templates WHEN NOT json_valid(NEW.data_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER valid_json_transaction_templates_data_json_update BEFORE UPDATE ON transaction_templates WHEN NOT json_valid(NEW.data_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER integer_money_budgets_insert BEFORE INSERT ON budgets WHEN (NEW.limit_minor IS NOT NULL AND (typeof(NEW.limit_minor)<>'integer' OR NEW.limit_minor>9000000000000000 OR NEW.limit_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_budgets_update BEFORE UPDATE ON budgets WHEN (NEW.limit_minor IS NOT NULL AND (typeof(NEW.limit_minor)<>'integer' OR NEW.limit_minor>9000000000000000 OR NEW.limit_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_budget_periods_insert BEFORE INSERT ON budget_periods WHEN (NEW.carry_minor IS NOT NULL AND (typeof(NEW.carry_minor)<>'integer' OR NEW.carry_minor>9000000000000000 OR NEW.carry_minor< -9000000000000000)) OR (NEW.limit_minor IS NOT NULL AND (typeof(NEW.limit_minor)<>'integer' OR NEW.limit_minor>9000000000000000 OR NEW.limit_minor< -9000000000000000)) OR (NEW.spent_minor IS NOT NULL AND (typeof(NEW.spent_minor)<>'integer' OR NEW.spent_minor>9000000000000000 OR NEW.spent_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_budget_periods_update BEFORE UPDATE ON budget_periods WHEN (NEW.carry_minor IS NOT NULL AND (typeof(NEW.carry_minor)<>'integer' OR NEW.carry_minor>9000000000000000 OR NEW.carry_minor< -9000000000000000)) OR (NEW.limit_minor IS NOT NULL AND (typeof(NEW.limit_minor)<>'integer' OR NEW.limit_minor>9000000000000000 OR NEW.limit_minor< -9000000000000000)) OR (NEW.spent_minor IS NOT NULL AND (typeof(NEW.spent_minor)<>'integer' OR NEW.spent_minor>9000000000000000 OR NEW.spent_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_savings_goals_insert BEFORE INSERT ON savings_goals WHEN (NEW.target_minor IS NOT NULL AND (typeof(NEW.target_minor)<>'integer' OR NEW.target_minor>9000000000000000 OR NEW.target_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_savings_goals_update BEFORE UPDATE ON savings_goals WHEN (NEW.target_minor IS NOT NULL AND (typeof(NEW.target_minor)<>'integer' OR NEW.target_minor>9000000000000000 OR NEW.target_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_savings_contributions_insert BEFORE INSERT ON savings_contributions WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_savings_contributions_update BEFORE UPDATE ON savings_contributions WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_debts_insert BEFORE INSERT ON debts WHEN (NEW.principal_minor IS NOT NULL AND (typeof(NEW.principal_minor)<>'integer' OR NEW.principal_minor>9000000000000000 OR NEW.principal_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_debts_update BEFORE UPDATE ON debts WHEN (NEW.principal_minor IS NOT NULL AND (typeof(NEW.principal_minor)<>'integer' OR NEW.principal_minor>9000000000000000 OR NEW.principal_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_debt_payments_insert BEFORE INSERT ON debt_payments WHEN (NEW.principal_minor IS NOT NULL AND (typeof(NEW.principal_minor)<>'integer' OR NEW.principal_minor>9000000000000000 OR NEW.principal_minor< -9000000000000000)) OR (NEW.interest_minor IS NOT NULL AND (typeof(NEW.interest_minor)<>'integer' OR NEW.interest_minor>9000000000000000 OR NEW.interest_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_debt_payments_update BEFORE UPDATE ON debt_payments WHEN (NEW.principal_minor IS NOT NULL AND (typeof(NEW.principal_minor)<>'integer' OR NEW.principal_minor>9000000000000000 OR NEW.principal_minor< -9000000000000000)) OR (NEW.interest_minor IS NOT NULL AND (typeof(NEW.interest_minor)<>'integer' OR NEW.interest_minor>9000000000000000 OR NEW.interest_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_loans_insert BEFORE INSERT ON loans WHEN (NEW.principal_minor IS NOT NULL AND (typeof(NEW.principal_minor)<>'integer' OR NEW.principal_minor>9000000000000000 OR NEW.principal_minor< -9000000000000000)) OR (NEW.monthly_fee IS NOT NULL AND (typeof(NEW.monthly_fee)<>'integer' OR NEW.monthly_fee>9000000000000000 OR NEW.monthly_fee< -9000000000000000)) OR (NEW.purchase_minor IS NOT NULL AND (typeof(NEW.purchase_minor)<>'integer' OR NEW.purchase_minor>9000000000000000 OR NEW.purchase_minor< -9000000000000000)) OR (NEW.down_payment_minor IS NOT NULL AND (typeof(NEW.down_payment_minor)<>'integer' OR NEW.down_payment_minor>9000000000000000 OR NEW.down_payment_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_loans_update BEFORE UPDATE ON loans WHEN (NEW.principal_minor IS NOT NULL AND (typeof(NEW.principal_minor)<>'integer' OR NEW.principal_minor>9000000000000000 OR NEW.principal_minor< -9000000000000000)) OR (NEW.monthly_fee IS NOT NULL AND (typeof(NEW.monthly_fee)<>'integer' OR NEW.monthly_fee>9000000000000000 OR NEW.monthly_fee< -9000000000000000)) OR (NEW.purchase_minor IS NOT NULL AND (typeof(NEW.purchase_minor)<>'integer' OR NEW.purchase_minor>9000000000000000 OR NEW.purchase_minor< -9000000000000000)) OR (NEW.down_payment_minor IS NOT NULL AND (typeof(NEW.down_payment_minor)<>'integer' OR NEW.down_payment_minor>9000000000000000 OR NEW.down_payment_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_loan_schedules_insert BEFORE INSERT ON loan_schedules WHEN (NEW.principal_minor IS NOT NULL AND (typeof(NEW.principal_minor)<>'integer' OR NEW.principal_minor>9000000000000000 OR NEW.principal_minor< -9000000000000000)) OR (NEW.interest_minor IS NOT NULL AND (typeof(NEW.interest_minor)<>'integer' OR NEW.interest_minor>9000000000000000 OR NEW.interest_minor< -9000000000000000)) OR (NEW.fee_minor IS NOT NULL AND (typeof(NEW.fee_minor)<>'integer' OR NEW.fee_minor>9000000000000000 OR NEW.fee_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_loan_schedules_update BEFORE UPDATE ON loan_schedules WHEN (NEW.principal_minor IS NOT NULL AND (typeof(NEW.principal_minor)<>'integer' OR NEW.principal_minor>9000000000000000 OR NEW.principal_minor< -9000000000000000)) OR (NEW.interest_minor IS NOT NULL AND (typeof(NEW.interest_minor)<>'integer' OR NEW.interest_minor>9000000000000000 OR NEW.interest_minor< -9000000000000000)) OR (NEW.fee_minor IS NOT NULL AND (typeof(NEW.fee_minor)<>'integer' OR NEW.fee_minor>9000000000000000 OR NEW.fee_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_subscriptions_insert BEFORE INSERT ON subscriptions WHEN (NEW.amount_minor IS NOT NULL AND (typeof(NEW.amount_minor)<>'integer' OR NEW.amount_minor>9000000000000000 OR NEW.amount_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_subscriptions_update BEFORE UPDATE ON subscriptions WHEN (NEW.amount_minor IS NOT NULL AND (typeof(NEW.amount_minor)<>'integer' OR NEW.amount_minor>9000000000000000 OR NEW.amount_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_subscription_prices_insert BEFORE INSERT ON subscription_prices WHEN (NEW.amount_minor IS NOT NULL AND (typeof(NEW.amount_minor)<>'integer' OR NEW.amount_minor>9000000000000000 OR NEW.amount_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_subscription_prices_update BEFORE UPDATE ON subscription_prices WHEN (NEW.amount_minor IS NOT NULL AND (typeof(NEW.amount_minor)<>'integer' OR NEW.amount_minor>9000000000000000 OR NEW.amount_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER valid_json_recurring_rules_data_json_insert BEFORE INSERT ON recurring_rules WHEN NOT json_valid(NEW.data_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER valid_json_recurring_rules_data_json_update BEFORE UPDATE ON recurring_rules WHEN NOT json_valid(NEW.data_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER integer_money_receipt_items_insert BEFORE INSERT ON receipt_items WHEN (NEW.total_minor IS NOT NULL AND (typeof(NEW.total_minor)<>'integer' OR NEW.total_minor>9000000000000000 OR NEW.total_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_receipt_items_update BEFORE UPDATE ON receipt_items WHEN (NEW.total_minor IS NOT NULL AND (typeof(NEW.total_minor)<>'integer' OR NEW.total_minor>9000000000000000 OR NEW.total_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_daily_summaries_insert BEFORE INSERT ON daily_summaries WHEN (NEW.income_minor IS NOT NULL AND (typeof(NEW.income_minor)<>'integer' OR NEW.income_minor>9000000000000000 OR NEW.income_minor< -9000000000000000)) OR (NEW.expense_minor IS NOT NULL AND (typeof(NEW.expense_minor)<>'integer' OR NEW.expense_minor>9000000000000000 OR NEW.expense_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_daily_summaries_update BEFORE UPDATE ON daily_summaries WHEN (NEW.income_minor IS NOT NULL AND (typeof(NEW.income_minor)<>'integer' OR NEW.income_minor>9000000000000000 OR NEW.income_minor< -9000000000000000)) OR (NEW.expense_minor IS NOT NULL AND (typeof(NEW.expense_minor)<>'integer' OR NEW.expense_minor>9000000000000000 OR NEW.expense_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_monthly_summaries_insert BEFORE INSERT ON monthly_summaries WHEN (NEW.income_minor IS NOT NULL AND (typeof(NEW.income_minor)<>'integer' OR NEW.income_minor>9000000000000000 OR NEW.income_minor< -9000000000000000)) OR (NEW.expense_minor IS NOT NULL AND (typeof(NEW.expense_minor)<>'integer' OR NEW.expense_minor>9000000000000000 OR NEW.expense_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_monthly_summaries_update BEFORE UPDATE ON monthly_summaries WHEN (NEW.income_minor IS NOT NULL AND (typeof(NEW.income_minor)<>'integer' OR NEW.income_minor>9000000000000000 OR NEW.income_minor< -9000000000000000)) OR (NEW.expense_minor IS NOT NULL AND (typeof(NEW.expense_minor)<>'integer' OR NEW.expense_minor>9000000000000000 OR NEW.expense_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_challenges_insert BEFORE INSERT ON challenges WHEN (NEW.goal_minor IS NOT NULL AND (typeof(NEW.goal_minor)<>'integer' OR NEW.goal_minor>9000000000000000 OR NEW.goal_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_challenges_update BEFORE UPDATE ON challenges WHEN (NEW.goal_minor IS NOT NULL AND (typeof(NEW.goal_minor)<>'integer' OR NEW.goal_minor>9000000000000000 OR NEW.goal_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER valid_json_audit_logs_data_json_insert BEFORE INSERT ON audit_logs WHEN NOT json_valid(NEW.data_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER valid_json_audit_logs_data_json_update BEFORE UPDATE ON audit_logs WHEN NOT json_valid(NEW.data_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER valid_json_saved_filters_data_json_insert BEFORE INSERT ON saved_filters WHEN NOT json_valid(NEW.data_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER valid_json_saved_filters_data_json_update BEFORE UPDATE ON saved_filters WHEN NOT json_valid(NEW.data_json)
 BEGIN SELECT RAISE(ABORT,'invalid structured data'); END;
-- @statement
CREATE TRIGGER integer_money_account_balances_insert BEFORE INSERT ON account_balances WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000)) OR (NEW.book_minor IS NOT NULL AND (typeof(NEW.book_minor)<>'integer' OR NEW.book_minor>9000000000000000 OR NEW.book_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_account_balances_update BEFORE UPDATE ON account_balances WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000)) OR (NEW.book_minor IS NOT NULL AND (typeof(NEW.book_minor)<>'integer' OR NEW.book_minor>9000000000000000 OR NEW.book_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_transaction_participants_insert BEFORE INSERT ON transaction_participants WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000)) OR (NEW.book_minor IS NOT NULL AND (typeof(NEW.book_minor)<>'integer' OR NEW.book_minor>9000000000000000 OR NEW.book_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER integer_money_transaction_participants_update BEFORE UPDATE ON transaction_participants WHEN (NEW.minor IS NOT NULL AND (typeof(NEW.minor)<>'integer' OR NEW.minor>9000000000000000 OR NEW.minor< -9000000000000000)) OR (NEW.book_minor IS NOT NULL AND (typeof(NEW.book_minor)<>'integer' OR NEW.book_minor>9000000000000000 OR NEW.book_minor< -9000000000000000))
 BEGIN SELECT RAISE(ABORT,'money must use integer minor units'); END;
-- @statement
CREATE TRIGGER immutable_participant_update BEFORE UPDATE ON transaction_participants WHEN (SELECT status FROM transactions WHERE id=OLD.transaction_id)<>'draft' BEGIN SELECT RAISE(ABORT,'revise the transaction to change allocations'); END;
-- @statement
CREATE TRIGGER immutable_participant_delete BEFORE DELETE ON transaction_participants WHEN (SELECT status FROM transactions WHERE id=OLD.transaction_id)<>'draft' BEGIN SELECT RAISE(ABORT,'revise the transaction to change allocations'); END;
-- @statement
CREATE TRIGGER validate_participant_insert BEFORE INSERT ON transaction_participants WHEN (SELECT status FROM transactions WHERE id=NEW.transaction_id)<>'draft'
 BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM transactions t,json_each(t.metadata_json,'$.participants') p WHERE t.id=NEW.transaction_id AND p.key=NEW.member_id AND p.value=NEW.minor AND p.type='integer') THEN RAISE(ABORT,'allocation differs from confirmed transaction') END; END;
