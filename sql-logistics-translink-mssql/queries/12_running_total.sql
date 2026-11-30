-- 12. Выручка нарастающим итогом с начала года: 2026 против 2025
-- Вопрос: насколько мы опережаем прошлый год на каждый месяц?
-- Приёмы: нарастающий итог SUM() OVER (PARTITION BY ... ORDER BY ... ROWS UNBOUNDED PRECEDING), самосоединение по месяцу
USE TransLink;
WITH m AS (
    SELECT YEAR(ship_date) AS yr, MONTH(ship_date) AS mn, SUM(revenue) AS revenue
    FROM dbo.shipments
    GROUP BY YEAR(ship_date), MONTH(ship_date)
), ytd AS (
    SELECT yr, mn, revenue,
           SUM(revenue) OVER (PARTITION BY yr ORDER BY mn ROWS UNBOUNDED PRECEDING) AS ytd_revenue
    FROM m
)
SELECT c.mn                                                           AS [month],
       CAST(p.ytd_revenue / 1e6 AS DECIMAL(10,1))                      AS ytd_2025_mln,
       CAST(c.ytd_revenue / 1e6 AS DECIMAL(10,1))                      AS ytd_2026_mln,
       CAST(100 * (c.ytd_revenue / p.ytd_revenue - 1) AS DECIMAL(5,1)) AS ytd_growth_pct
FROM ytd c
JOIN ytd p ON p.yr = 2025 AND p.mn = c.mn
WHERE c.yr = 2026
ORDER BY c.mn;
