-- 03. Прибыльность маршрутов: маржа, выручка и прибыль на км, квартиль
-- Вопрос: какие маршруты кормят компанию, а какие работают «в ноль»?
-- Приёмы: агрегаты, NTILE(4), доля в итоге через SUM() OVER ()
USE TransLink;
WITH r AS (
    SELECT s.route_id,
           SUM(s.revenue)                  AS revenue,
           SUM(s.revenue - s.total_cost)   AS profit,
           SUM(s.distance_km)              AS km
    FROM dbo.shipments s
    WHERE s.ship_date >= '2026-01-01'
    GROUP BY s.route_id
)
SELECT rt.route_name, rt.route_type,
       CAST(r.revenue / 1e6 AS DECIMAL(10,1))                         AS revenue_mln,
       CAST(100 * r.profit / r.revenue AS DECIMAL(5,1))               AS margin_pct,
       CAST(r.profit / r.km AS DECIMAL(8,1))                          AS profit_per_km,
       CAST(100 * r.profit / SUM(r.profit) OVER () AS DECIMAL(5,1))   AS profit_share_pct,
       NTILE(4) OVER (ORDER BY r.profit / r.revenue DESC)             AS margin_quartile
FROM r
JOIN dbo.routes rt ON rt.route_id = r.route_id
ORDER BY margin_pct DESC;
