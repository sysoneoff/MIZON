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
