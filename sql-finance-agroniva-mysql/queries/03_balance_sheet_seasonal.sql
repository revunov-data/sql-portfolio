-- 03. Баланс на пяти датах: видна сезонность агробизнеса
-- Вопрос: как меняются запасы, посевы и долг в течение года?
-- Приёмы: сводная по датам через условную агрегацию, итоги разделов через WITH ROLLUP, контрольная строка
USE agroniva_fin;
SELECT IF(GROUPING(section), '4. КОНТРОЛЬ: Активы − Пассивы', section)            AS section,
       IF(GROUPING(report_line), IF(GROUPING(section), '', 'Итого раздел'), report_line) AS line,
       ROUND(IF(GROUPING(section), SUM(CASE WHEN month_end = '2024-12-31' THEN sv END), SUM(CASE WHEN month_end = '2024-12-31' THEN v END)) / 1e6, 1) AS at_2024_12_31,
       ROUND(IF(GROUPING(section), SUM(CASE WHEN month_end = '2025-06-30' THEN sv END), SUM(CASE WHEN month_end = '2025-06-30' THEN v END)) / 1e6, 1) AS at_2025_06_30,
       ROUND(IF(GROUPING(section), SUM(CASE WHEN month_end = '2025-12-31' THEN sv END), SUM(CASE WHEN month_end = '2025-12-31' THEN v END)) / 1e6, 1) AS at_2025_12_31,
       ROUND(IF(GROUPING(section), SUM(CASE WHEN month_end = '2026-06-30' THEN sv END), SUM(CASE WHEN month_end = '2026-06-30' THEN v END)) / 1e6, 1) AS at_2026_06_30,
       ROUND(IF(GROUPING(section), SUM(CASE WHEN month_end = '2026-09-30' THEN sv END), SUM(CASE WHEN month_end = '2026-09-30' THEN v END)) / 1e6, 1) AS at_2026_09_30
FROM (
    SELECT month_end, report_line,
           CASE account_type WHEN 'Актив' THEN '1. АКТИВЫ' WHEN 'Обязательство' THEN '2. ОБЯЗАТЕЛЬСТВА' ELSE '3. КАПИТАЛ' END AS section,
           balance AS v,
           -- для общей итоговой строки пассивы берём со знаком минус: итог = Активы − (Обязательства + Капитал)
           balance * IF(account_type = 'Актив', 1, -1) AS sv
    FROM v_balance_month
    WHERE month_end IN ('2024-12-31', '2025-06-30', '2025-12-31', '2026-06-30', '2026-09-30')
) b
GROUP BY section, report_line WITH ROLLUP;
