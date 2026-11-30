-- 01. Оборотно-сальдовая ведомость за январь–сентябрь 2026
-- Вопрос: какие остатки и обороты по каждому счёту за период?
-- Приёмы: условная агрегация по датам (FILTER), сальдо в «натуральном» знаке счёта, итоговая строка через GROUPING SETS
SET search_path TO fin;
WITH t AS (
    SELECT a.account_code, a.account_name, a.normal_side,
           COALESCE(SUM(l.debit - l.credit) FILTER (WHERE e.entry_date <  DATE '2026-01-01'), 0) AS open_dc,
           COALESCE(SUM(l.debit)  FILTER (WHERE e.entry_date BETWEEN '2026-01-01' AND '2026-09-30'), 0) AS turn_debit,
           COALESCE(SUM(l.credit) FILTER (WHERE e.entry_date BETWEEN '2026-01-01' AND '2026-09-30'), 0) AS turn_credit
    FROM chart_of_accounts a
    LEFT JOIN journal_lines l   ON l.account_code = a.account_code
    LEFT JOIN journal_entries e ON e.entry_id = l.entry_id
    GROUP BY a.account_code, a.account_name, a.normal_side
)
SELECT COALESCE(account_code, 'ИТОГО')                                  AS account,
       COALESCE(MAX(account_name), '')                                  AS account_name,
       ROUND(SUM(GREATEST(open_dc, 0)) / 1e6, 2)                        AS open_debit_mln,
       ROUND(SUM(GREATEST(-open_dc, 0)) / 1e6, 2)                       AS open_credit_mln,
       ROUND(SUM(turn_debit) / 1e6, 2)                                  AS turnover_debit_mln,
       ROUND(SUM(turn_credit) / 1e6, 2)                                 AS turnover_credit_mln,
       ROUND(SUM(GREATEST(open_dc + turn_debit - turn_credit, 0)) / 1e6, 2)  AS close_debit_mln,
       ROUND(SUM(GREATEST(-(open_dc + turn_debit - turn_credit), 0)) / 1e6, 2) AS close_credit_mln
FROM t
GROUP BY GROUPING SETS ((account_code), ())
ORDER BY account_code NULLS LAST;
-- Дебетовые и кредитовые итоги попарно равны — признак корректной двойной записи
