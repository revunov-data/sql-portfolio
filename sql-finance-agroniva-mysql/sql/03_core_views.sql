-- Базовые представления для трёх форм отчётности
USE agroniva_fin;

-- Отчётные месяцы (рекурсивный CTE внутри представления)
CREATE OR REPLACE VIEW v_months AS
WITH RECURSIVE m (month) AS (
    SELECT DATE '2024-01-01'
    UNION ALL
    SELECT month + INTERVAL 1 MONTH FROM m WHERE month < DATE '2026-09-01'
)
SELECT month, LAST_DAY(month) AS month_end,
       -- маркетинговый сезон: июль–июнь, например «2025/26»
       CONCAT(YEAR(month) - (MONTH(month) < 7), '/', RIGHT(YEAR(month) - (MONTH(month) < 7) + 1, 2)) AS season
FROM m;

-- Обороты по счетам за месяц в «натуральном» знаке счёта
CREATE OR REPLACE VIEW v_account_month AS
SELECT DATE_FORMAT(e.entry_date, '%Y-%m-01') + INTERVAL 0 DAY                            AS month,
       l.account_code, a.account_type, a.statement, a.report_line, a.line_order,
       SUM(CASE WHEN a.normal_side = 'D' THEN l.debit - l.credit ELSE l.credit - l.debit END) AS amount
FROM journal_lines l
JOIN journal_entries e   ON e.entry_id = l.entry_id
JOIN chart_of_accounts a ON a.account_code = l.account_code
GROUP BY month, l.account_code, a.account_type, a.statement, a.report_line, a.line_order;

-- P&L по месяцам
CREATE OR REPLACE VIEW v_pnl_month AS
SELECT m.month, m.season,
       COALESCE(SUM(CASE WHEN am.report_line = 'Выручка'                   THEN am.amount END), 0) AS revenue,
       COALESCE(SUM(CASE WHEN am.report_line = 'Себестоимость продаж'      THEN am.amount END), 0) AS cogs,
       COALESCE(SUM(CASE WHEN am.report_line = 'Общехозяйственные расходы' THEN am.amount END), 0) AS overheads,
       COALESCE(SUM(CASE WHEN am.report_line = 'Амортизация'               THEN am.amount END), 0) AS depreciation,
       COALESCE(SUM(CASE WHEN am.report_line = 'Процентные расходы'        THEN am.amount END), 0) AS interest,
       COALESCE(SUM(CASE WHEN am.report_line = 'Единый налог'              THEN am.amount END), 0) AS single_tax
FROM v_months m
LEFT JOIN v_account_month am ON am.month = m.month AND am.statement = 'PL'
GROUP BY m.month, m.season;

-- Остатки балансовых строк на конец месяца: нарастающий итог оборотов (оконная сумма)
-- + накопленный финансовый результат в строке «Нераспределённая прибыль»
CREATE OR REPLACE VIEW v_balance_month AS
WITH grid AS (
    SELECT m.month, m.month_end, a.account_code, a.account_type, a.report_line, a.line_order,
           COALESCE(am.amount, 0) * IF(a.account_code = '1590', -1, 1) AS amount
    FROM v_months m
    CROSS JOIN chart_of_accounts a
    LEFT JOIN v_account_month am ON am.month = m.month AND am.account_code = a.account_code
    WHERE a.statement = 'BS'
), cum AS (
    SELECT month, month_end, account_type, report_line, line_order,
           SUM(amount) OVER (PARTITION BY account_code ORDER BY month) AS balance
    FROM grid
), ni AS (
    SELECT month, SUM(revenue - cogs - overheads - depreciation - interest - single_tax) OVER (ORDER BY month) AS cum_net_income
    FROM v_pnl_month
)
SELECT c.month_end, c.account_type, c.report_line, c.line_order,
       SUM(c.balance) + IF(c.report_line = 'Нераспределённая прибыль', MAX(ni.cum_net_income), 0) AS balance
FROM cum c JOIN ni ON ni.month = c.month
GROUP BY c.month_end, c.account_type, c.report_line, c.line_order;
