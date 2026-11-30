-- 08. Перерасход топлива: фактический расход л/100 км против нормы по машинам
-- Вопрос: какие машины «пьют» больше нормы — проверить технику и водителей
-- Приёмы: агрегат по машине, сравнение с нормой, TOP с ORDER BY, вычисление возраста
USE TransLink;
SELECT TOP (10)
       v.vehicle_id, v.vehicle_type,
       2026 - v.year_built                                                           AS age_years,
       v.fuel_norm_l100,
       CAST(100 * SUM(s.fuel_l) / SUM(s.distance_km) AS DECIMAL(5,1))                AS actual_l100,
       CAST(100 * (100 * SUM(s.fuel_l) / SUM(s.distance_km) / v.fuel_norm_l100 - 1) AS DECIMAL(5,1)) AS overuse_pct,
       CAST(SUM(s.fuel_l) - SUM(s.distance_km) * v.fuel_norm_l100 / 100 AS DECIMAL(10,0)) AS extra_litres
FROM dbo.shipments s
JOIN dbo.vehicles v ON v.vehicle_id = s.vehicle_id
WHERE s.ship_date >= '2026-01-01'
GROUP BY v.vehicle_id, v.vehicle_type, v.year_built, v.fuel_norm_l100
ORDER BY overuse_pct DESC;
