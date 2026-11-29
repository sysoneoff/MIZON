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
