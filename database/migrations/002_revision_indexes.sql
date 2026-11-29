CREATE INDEX tx_title_search ON transactions(profile_id,title COLLATE NOCASE);
-- @statement
CREATE INDEX audit_history ON audit_logs(profile_id,entity_type,entity_id,created_at DESC);
-- @statement
CREATE TRIGGER protect_posted_fields BEFORE UPDATE OF profile_id,kind,happened_at,local_date,replaces_id,import_batch_id,occurrence_id ON transactions
 WHEN OLD.status<>'draft'
 BEGIN SELECT RAISE(ABORT,'financial fields are immutable; create a revision'); END;
