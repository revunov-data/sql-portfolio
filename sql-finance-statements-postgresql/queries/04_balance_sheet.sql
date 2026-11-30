-- 04. Бухгалтерский баланс на 31.12.2024, 31.12.2025 и 30.09.2026
-- Вопрос: как изменились активы, долг и капитал? Сходится ли баланс?
-- Приёмы: сводная по датам через FILTER, разделы и итоги через GROUPING SETS, контрольная строка, сортировка по порядку строк отчёта
SET search_path TO fin;
WITH b AS (
    SELECT CASE account_type WHEN 'Актив' THEN '1. АКТИВЫ' WHEN 'Обязательство' THEN '2. ОБЯЗАТЕЛЬСТВА' ELSE '3. КАПИТАЛ' END AS section,
           report_line, line_order, month_end, balance
    FROM v_balance_month
    WHERE month_end IN ('2024-12-31', '2025-12-31', '2026-09-30')
), report AS (
    SELECT section,
           COALESCE(report_line, 'Итого ' || LOWER(SUBSTRING(section FROM 4)))      AS line,
           COALESCE(line_order, 999)                                                AS sort_key,
           SUM(balance) FILTER (WHERE month_end = '2024-12-31')                     AS v2024,
           SUM(balance) FILTER (WHERE month_end = '2025-12-31')                     AS v2025,
           SUM(balance) FILTER (WHERE month_end = '2026-09-30')                     AS v2026
    FROM b
    GROUP BY GROUPING SETS ((section, report_line, line_order), (section))
    UNION ALL
    SELECT '4. КОНТРОЛЬ', 'Активы − (Обязательства + Капитал)', 0,
           SUM(CASE WHEN section = '1. АКТИВЫ' THEN balance ELSE -balance END) FILTER (WHERE month_end = '2024-12-31'),
           SUM(CASE WHEN section = '1. АКТИВЫ' THEN balance ELSE -balance END) FILTER (WHERE month_end = '2025-12-31'),
           SUM(CASE WHEN section = '1. АКТИВЫ' THEN balance ELSE -balance END) FILTER (WHERE month_end = '2026-09-30')
    FROM b
)
SELECT section, line,
       ROUND(v2024 / 1e6, 1) AS at_2024_12_31,
       ROUND(v2025 / 1e6, 1) AS at_2025_12_31,
       ROUND(v2026 / 1e6, 1) AS at_2026_09_30
FROM report
ORDER BY section, sort_key;
-- Нераспределённая прибыль = остаток счёта 3100 + накопленный результат P&L (счета доходов и расходов не закрываются)
