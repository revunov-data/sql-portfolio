-- 01. P&L по маркетинговым сезонам (июль–июнь) и сравнение июля–сентября 2026 с 2025
-- Вопрос: сколько компания зарабатывает за полный сельскохозяйственный цикл?
-- Приёмы: агрегация по сезону из представления-календаря, разворот столбцов в строки через UNION ALL
USE agroniva_fin;
WITH s AS (
    -- полные сезоны
    SELECT season AS period, revenue, cogs, overheads, depreciation, interest, single_tax
    FROM v_pnl_month WHERE season IN ('2024/25', '2025/26')
    UNION ALL
    -- первые три месяца сезона для сравнения год к году (июль–сентябрь 2025 входят и в сезон 2025/26)
    SELECT CONCAT('Q1 ', season), revenue, cogs, overheads, depreciation, interest, single_tax
    FROM v_pnl_month WHERE MONTH(month) BETWEEN 7 AND 9 AND season IN ('2025/26', '2026/27')
), agg AS (
    SELECT period, SUM(revenue) r, SUM(cogs) c, SUM(overheads) o, SUM(depreciation) d, SUM(interest) i, SUM(single_tax) t
    FROM s
    GROUP BY period
), lines AS (
    SELECT period, 1 AS n, 'Выручка' AS line, r AS v FROM agg
    UNION ALL SELECT period, 2,  'Себестоимость продаж',          -c FROM agg
    UNION ALL SELECT period, 3,  'Валовая прибыль',               r - c FROM agg
    UNION ALL SELECT period, 4,  'Общехозяйственные расходы',     -o FROM agg
    UNION ALL SELECT period, 5,  'EBITDA',                        r - c - o FROM agg
    UNION ALL SELECT period, 6,  'Амортизация',                   -d FROM agg
    UNION ALL SELECT period, 7,  'Процентные расходы',            -i FROM agg
    UNION ALL SELECT period, 8,  'Единый налог',                  -t FROM agg
    UNION ALL SELECT period, 9,  'Чистая прибыль',                r - c - o - d - i - t FROM agg
    UNION ALL SELECT period, 10, 'Валовая маржа, %',              100 * (r - c) / r FROM agg
    UNION ALL SELECT period, 11, 'Маржа EBITDA, %',               100 * (r - c - o) / r FROM agg
)
SELECT line,
       ROUND(MAX(CASE WHEN period = '2024/25'    THEN v END) / IF(n <= 9, 1e6, 1), 1) AS season_2024_25,
       ROUND(MAX(CASE WHEN period = '2025/26'    THEN v END) / IF(n <= 9, 1e6, 1), 1) AS season_2025_26,
       ROUND(MAX(CASE WHEN period = 'Q1 2025/26' THEN v END) / IF(n <= 9, 1e6, 1), 1) AS jul_sep_2025,
       ROUND(MAX(CASE WHEN period = 'Q1 2026/27' THEN v END) / IF(n <= 9, 1e6, 1), 1) AS jul_sep_2026
FROM lines
GROUP BY n, line
ORDER BY n;
-- Суммы — млн грн, строки 10–11 — проценты
