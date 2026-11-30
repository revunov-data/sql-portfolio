-- 00. Проверка качества данных
-- Вопрос: нет ли нелогичных дат, нулевых пробегов и расхождений флага OTD?
-- Приёмы: UNION ALL, CAST, условная агрегация SUM(CASE ...)
USE TransLink;
SELECT N'Перевозок' AS check_name, CAST(COUNT(*) AS NVARCHAR(40)) AS result FROM dbo.shipments
UNION ALL SELECT N'Период', CONVERT(NVARCHAR(10), MIN(ship_date), 23) + N' — ' + CONVERT(NVARCHAR(10), MAX(ship_date), 23) FROM dbo.shipments
UNION ALL SELECT N'Доставка раньше отправки', CAST(SUM(CASE WHEN actual_delivery < ship_date THEN 1 ELSE 0 END) AS NVARCHAR(40)) FROM dbo.shipments
UNION ALL SELECT N'Нулевой пробег', CAST(SUM(CASE WHEN distance_km <= 0 THEN 1 ELSE 0 END) AS NVARCHAR(40)) FROM dbo.shipments
UNION ALL SELECT N'Флаг on_time не совпадает с датами',
                 CAST(SUM(CASE WHEN on_time = 1 AND actual_delivery > planned_delivery THEN 1
                               WHEN on_time = 0 AND actual_delivery <= planned_delivery THEN 1 ELSE 0 END) AS NVARCHAR(40))
          FROM dbo.shipments
UNION ALL SELECT N'Вес больше грузоподъёмности', CAST(COUNT(*) AS NVARCHAR(40))
          FROM dbo.shipments s JOIN dbo.vehicles v ON v.vehicle_id = s.vehicle_id WHERE s.weight_kg > v.capacity_kg;
