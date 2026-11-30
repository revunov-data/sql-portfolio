-- 09. Стоимость ремонта и простоя в зависимости от возраста машины
-- Вопрос: когда выгоднее обновлять парк?
-- Приёмы: CROSS APPLY для вычисляемой группы, агрегаты, затраты на км пробега
USE TransLink;
WITH km AS (
    SELECT vehicle_id, SUM(distance_km) AS km FROM dbo.shipments GROUP BY vehicle_id
), m AS (
    SELECT vehicle_id, SUM(repair_cost) AS repair_cost, SUM(downtime_days) AS downtime_days
    FROM dbo.maintenance GROUP BY vehicle_id
)
SELECT ag.age_group,
       COUNT(*)                                                     AS vehicles,
       CAST(SUM(m.repair_cost) / COUNT(*) / 1e3 AS DECIMAL(8,1))    AS repair_per_vehicle_ths,
       CAST(SUM(m.repair_cost) / SUM(km.km) AS DECIMAL(6,2))        AS repair_per_km,
       CAST(1.0 * SUM(m.downtime_days) / COUNT(*) AS DECIMAL(5,1))  AS downtime_days_per_vehicle
FROM dbo.vehicles v
JOIN m  ON m.vehicle_id = v.vehicle_id
JOIN km ON km.vehicle_id = v.vehicle_id
CROSS APPLY (SELECT CASE WHEN 2026 - v.year_built <= 3 THEN N'1. до 3 лет'
                         WHEN 2026 - v.year_built <= 7 THEN N'2. 4–7 лет'
                         ELSE N'3. 8+ лет' END AS age_group) ag
GROUP BY ag.age_group
ORDER BY ag.age_group;
