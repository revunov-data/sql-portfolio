-- Базовые представления, на которых строятся все три формы отчётности
SET search_path TO fin;

-- Обороты по счёту за месяц в «натуральном» знаке: для активов и расходов — дебет минус кредит,
-- для обязательств, капитала и доходов — кредит минус дебет
CREATE OR REPLACE VIEW v_account_month AS
SELECT DATE_TRUNC('month', e.entry_date)::date AS month,
       l.account_code,
       a.account_type, a.statement, a.report_line, a.line_order, a.cash_flow_activity,
       SUM(CASE WHEN a.normal_side = 'D' THEN l.debit - l.credit ELSE l.credit - l.debit END) AS amount
FROM journal_lines l
JOIN journal_entries e   ON e.entry_id = l.entry_id
JOIN chart_of_accounts a ON a.account_code = l.account_code
GROUP BY 1, l.account_code, a.account_type, a.statement, a.report_line, a.line_order, a.cash_flow_activity;

-- Календарь отчётных месяцев
CREATE OR REPLACE VIEW v_months AS
SELECT gs::date AS month, (gs + INTERVAL '1 month - 1 day')::date AS month_end
FROM GENERATE_SERIES(DATE '2024-01-01', DATE '2026-09-01', INTERVAL '1 month') gs;

-- P&L по месяцам: одна строка = месяц, все ключевые строки отчёта в столбцах
CREATE OR REPLACE VIEW v_pnl_month AS
SELECT m.month,
       COALESCE(SUM(amount) FILTER (WHERE report_line = 'Выручка'), 0)               AS revenue,
       COALESCE(SUM(amount) FILTER (WHERE report_line = 'Себестоимость продаж'), 0)  AS cogs,
       COALESCE(SUM(amount) FILTER (WHERE report_line = 'Операционные расходы'), 0)  AS opex,
       COALESCE(SUM(amount) FILTER (WHERE report_line = 'Амортизация'), 0)           AS depreciation,
       COALESCE(SUM(amount) FILTER (WHERE report_line = 'Процентные расходы'), 0)    AS interest,
       COALESCE(SUM(amount) FILTER (WHERE report_line = 'Налог на прибыль'), 0)      AS income_tax
FROM v_months m
LEFT JOIN v_account_month am ON am.month = m.month AND am.statement = 'PL'
GROUP BY m.month;

-- Остатки балансовых счетов на конец каждого месяца (нарастающим итогом)
-- Текущий финансовый результат (P&L счета ещё не закрыты) добавляется к нераспределённой прибыли
CREATE OR REPLACE VIEW v_balance_month AS
WITH bs AS (
    SELECT m.month_end, a.report_line, a.line_order, a.account_type,
           COALESCE(SUM(am.amount * CASE WHEN a.account_code = '1590' THEN -1 ELSE 1 END), 0) AS balance
    FROM v_months m
    CROSS JOIN chart_of_accounts a
    LEFT JOIN v_account_month am ON am.account_code = a.account_code AND am.month <= m.month
    WHERE a.statement = 'BS'
    GROUP BY m.month_end, a.report_line, a.line_order, a.account_type
), profit AS (                                         -- накопленная прибыль из P&L счетов
    SELECT m.month_end,
           SUM(p.revenue - p.cogs - p.opex - p.depreciation - p.interest - p.income_tax) AS cum_net_income
    FROM v_months m JOIN v_pnl_month p ON p.month <= m.month
    GROUP BY m.month_end
)
SELECT bs.month_end, bs.report_line, bs.line_order, bs.account_type,
       bs.balance + CASE WHEN bs.report_line = 'Нераспределённая прибыль' THEN pr.cum_net_income ELSE 0 END AS balance
FROM bs JOIN profit pr USING (month_end);
