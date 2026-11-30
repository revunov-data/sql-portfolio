-- 00. Контроль целостности учёта
-- Вопрос: сбалансированы ли проводки и выполняется ли уравнение баланса в каждом месяце?
-- Приёмы: HAVING для поиска несбалансированных проводок, проверка «Активы = Обязательства + Капитал» по всем месяцам
SET search_path TO fin;
SELECT 'Несбалансированных проводок' AS check_name,
       COUNT(*)::text AS result
FROM (SELECT entry_id FROM journal_lines GROUP BY entry_id HAVING SUM(debit) <> SUM(credit)) x
UNION ALL
SELECT 'Сальдо пробного баланса (дебет − кредит)', TO_CHAR(SUM(debit) - SUM(credit), 'FM999G999G990D00') FROM journal_lines
UNION ALL
SELECT 'Месяцев, где Активы ≠ Обязательства + Капитал', COUNT(*)::text
FROM (SELECT month_end,
             SUM(balance) FILTER (WHERE account_type = 'Актив')
           - SUM(balance) FILTER (WHERE account_type IN ('Обязательство', 'Капитал')) AS gap
      FROM v_balance_month GROUP BY month_end) b
WHERE ABS(gap) > 0.01
UNION ALL
SELECT 'Проводок в журнале', COUNT(*)::text FROM journal_entries;
