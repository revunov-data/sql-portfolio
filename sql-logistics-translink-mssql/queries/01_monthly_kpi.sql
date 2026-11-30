-- 01. Месячные KPI 2026 года: перевозки, выручка, OTD, маржа, себестоимость 1 км
-- Вопрос: как работает компания месяц к месяцу?
-- Приёмы: DATEFROMPARTS, агрегаты, CAST к DECIMAL, LAG для прироста
USE TransLink;
WITH m AS (
    SELECT DATEFROMPARTS(YEAR(ship_date), MONTH(ship_date), 1)  AS month_start,
           COUNT(*)                                             AS shipments,
           SUM(revenue)                                         AS revenue,
           SUM(total_cost)                                      AS cost,
           SUM(distance_km)                                     AS km,
           AVG(CAST(on_time AS DECIMAL(5,2)))                   AS otd
    FROM dbo.shipments
    WHERE ship_date >= '2026-01-01'
    GROUP BY DATEFROMPARTS(YEAR(ship_date), MONTH(ship_date), 1)
)
SELECT FORMAT(month_start, 'yyyy-MM')                                        AS [month],
       shipments,
       CAST(revenue / 1e6 AS DECIMAL(10,1))                                  AS revenue_mln,
       CAST(100 * otd AS DECIMAL(5,1))                                       AS otd_pct,
       CAST(100 * (revenue - cost) / revenue AS DECIMAL(5,1))                AS margin_pct,
       CAST(cost / km AS DECIMAL(6,1))                                       AS cost_per_km,
       CAST(100.0 * (revenue / LAG(revenue) OVER (ORDER BY month_start) - 1) AS DECIMAL(6,1)) AS revenue_mom_pct
FROM m
ORDER BY month_start;
