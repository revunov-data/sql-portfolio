-- 07. Загрузка парка по типам ТС: доля дней, когда машина была в рейсе (2026)
-- Вопрос: хватает ли машин и где простаивает техника?
-- Приёмы: рекурсивный CTE-календарь, JOIN по диапазону дат, COUNT(DISTINCT) машино-дней
USE TransLink;
WITH days AS (
    SELECT CAST('2026-01-01' AS DATE) AS d
    UNION ALL
    SELECT DATEADD(DAY, 1, d) FROM days WHERE d < '2026-09-30'
), busy AS (
    SELECT DISTINCT s.vehicle_id, dd.d
    FROM dbo.shipments s
    JOIN days dd ON dd.d BETWEEN s.ship_date AND DATEADD(DAY, 1, s.actual_delivery)   -- +1 день на обратный путь
)
SELECT v.vehicle_type,
       COUNT(DISTINCT v.vehicle_id)                                                  AS vehicles,
       COUNT(b.d)                                                                    AS busy_vehicle_days,
       CAST(100.0 * COUNT(b.d) / (COUNT(DISTINCT v.vehicle_id) * 273) AS DECIMAL(5,1)) AS utilization_pct
FROM dbo.vehicles v
LEFT JOIN busy b ON b.vehicle_id = v.vehicle_id
GROUP BY v.vehicle_type
ORDER BY utilization_pct DESC
OPTION (MAXRECURSION 400);
