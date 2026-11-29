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
