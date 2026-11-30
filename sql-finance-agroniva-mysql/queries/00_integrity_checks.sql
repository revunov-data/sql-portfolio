-- 00. Контроль учёта: сбалансированность проводок и уравнение баланса
-- Вопрос: можно ли доверять отчётам, построенным на журнале?
-- Приёмы: HAVING, подзапросы, условная агрегация
USE agroniva_fin;
SELECT 'Несбалансированных проводок' AS check_name,
       CAST(COUNT(*) AS CHAR) AS result
FROM (SELECT entry_id FROM journal_lines GROUP BY entry_id HAVING SUM(debit) <> SUM(credit)) x
UNION ALL
SELECT 'Месяцев, где Активы ≠ Обязательства + Капитал', CAST(COUNT(*) AS CHAR)
FROM (SELECT month_end,
             SUM(CASE WHEN account_type = 'Актив' THEN balance ELSE -balance END) AS gap
      FROM v_balance_month GROUP BY month_end) b
WHERE ABS(gap) > 0.01
UNION ALL
SELECT 'Выручка в учёте = выручка по контрактам',
       IF(ABS((SELECT SUM(credit - debit) FROM journal_lines WHERE account_code = '4000')
            - (SELECT SUM(revenue_uah) FROM sales_contracts)) < 1, 'да', 'нет');
