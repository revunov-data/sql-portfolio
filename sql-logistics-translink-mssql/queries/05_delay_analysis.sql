-- 05. Опоздания: на сколько дней опаздываем, по типу маршрута и сезону
-- Вопрос: зимой опаздываем чаще? Насколько сильно?
-- Приёмы: DATEDIFF, CASE по месяцу (сезон), AVG по подмножеству
USE TransLink;
SELECT r.route_type,
       CASE WHEN MONTH(s.ship_date) IN (12, 1, 2) THEN N'Зима'
            WHEN MONTH(s.ship_date) IN (3, 4, 5)  THEN N'Весна'
            WHEN MONTH(s.ship_date) IN (6, 7, 8)  THEN N'Лето'
            ELSE N'Осень' END                                                             AS season,
       COUNT(*)                                                                           AS shipments,
       CAST(100.0 * SUM(CASE WHEN s.on_time = 0 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,1)) AS late_pct,
       CAST(AVG(CASE WHEN s.on_time = 0
                     THEN 1.0 * DATEDIFF(DAY, s.planned_delivery, s.actual_delivery) END) AS DECIMAL(4,2)) AS avg_delay_days_if_late
FROM dbo.shipments s
JOIN dbo.routes r ON r.route_id = s.route_id
GROUP BY r.route_type,
         CASE WHEN MONTH(s.ship_date) IN (12, 1, 2) THEN N'Зима'
              WHEN MONTH(s.ship_date) IN (3, 4, 5)  THEN N'Весна'
              WHEN MONTH(s.ship_date) IN (6, 7, 8)  THEN N'Лето'
              ELSE N'Осень' END
ORDER BY r.route_type, late_pct DESC;
