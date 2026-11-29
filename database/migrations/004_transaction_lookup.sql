CREATE INDEX tx_duplicate_and_count ON transactions(profile_id,status,kind,title COLLATE NOCASE,local_date);
