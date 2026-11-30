-- 08. Выручка сети по дням со скользящим средним за 7 дней (сентябрь 2026)
-- Вопрос: какой тренд без «шума» выходных?
-- Приёмы: оконная рамка ROWS BETWEEN 6 PRECEDING AND CURRENT ROW, LAG
SET search_path TO retail;
WITH d AS (
    SELECT sale_date, SUM(revenue) AS revenue
    FROM sales_daily
    WHERE sale_date >= DATE '2026-08-20'
    GROUP BY sale_date
), w AS (
    SELECT sale_date,
           revenue,
           AVG(revenue) OVER (ORDER BY sale_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS ma7,
           LAG(revenue, 7) OVER (ORDER BY sale_date)                                    AS same_day_last_week
    FROM d
)
SELECT sale_date, TO_CHAR(sale_date, 'Dy') AS dow,
       ROUND(revenue / 1e6, 1)                                         AS revenue_mln,
       ROUND(ma7 / 1e6, 1)                                             AS ma7_mln,
       ROUND(100 * (revenue / NULLIF(same_day_last_week, 0) - 1), 1)   AS wow_pct
FROM w
WHERE sale_date >= DATE '2026-09-01'
ORDER BY sale_date;
