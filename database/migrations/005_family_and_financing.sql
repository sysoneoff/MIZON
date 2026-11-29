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
