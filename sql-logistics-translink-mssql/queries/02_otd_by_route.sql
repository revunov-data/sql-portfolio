-- 02. Доставка вовремя (OTD) по маршрутам: худшие маршруты и отставание от цели 95%
-- Вопрос: где мы чаще всего опаздываем?
-- Приёмы: JOIN, RANK() OVER, CASE, HAVING
USE TransLink;
SELECT RANK() OVER (ORDER BY AVG(CAST(s.on_time AS DECIMAL(5,3)))) AS worst_rank,
       r.route_name, r.route_type,
       COUNT(*)                                                    AS shipments,
       CAST(100 * AVG(CAST(s.on_time AS DECIMAL(5,3))) AS DECIMAL(5,1)) AS otd_pct,
       SUM(CASE WHEN s.on_time = 0 THEN 1 ELSE 0 END)              AS late_shipments,
       CASE WHEN AVG(CAST(s.on_time AS DECIMAL(5,3))) < 0.95 THEN N'Ниже цели' ELSE N'В норме' END AS status
FROM dbo.shipments s
JOIN dbo.routes r ON r.route_id = s.route_id
WHERE s.ship_date >= '2026-01-01'
GROUP BY r.route_name, r.route_type
HAVING COUNT(*) >= 100
ORDER BY worst_rank;
