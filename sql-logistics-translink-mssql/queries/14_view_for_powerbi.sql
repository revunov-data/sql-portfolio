-- 14. Представление для Power BI: перевозка + справочники + рассчитанные поля
-- Вопрос: как отдать BI плоскую таблицу с готовыми метриками?
-- Приёмы: CREATE OR ALTER VIEW, JOIN справочников, DATEDIFF, IIF
USE TransLink;
GO
CREATE OR ALTER VIEW dbo.vw_shipment_kpi AS
SELECT s.shipment_id, s.ship_date,
       DATEFROMPARTS(YEAR(s.ship_date), MONTH(s.ship_date), 1)  AS month_start,
       c.client_name, c.industry,
       r.route_name, r.route_type,
       v.vehicle_type,
       s.service, s.weight_kg, s.distance_km,
       s.revenue, s.total_cost,
       s.revenue - s.total_cost                                 AS profit,
       s.on_time,
       DATEDIFF(DAY, s.planned_delivery, s.actual_delivery)     AS delay_days,
       IIF(s.damaged = 1, N'Повреждение', N'Без повреждений')   AS damage_status
FROM dbo.shipments s
JOIN dbo.clients  c ON c.client_id  = s.client_id
JOIN dbo.routes   r ON r.route_id   = s.route_id
JOIN dbo.vehicles v ON v.vehicle_id = s.vehicle_id;
GO
SELECT TOP (5) route_name, COUNT(*) AS shipments, SUM(profit) AS profit
FROM dbo.vw_shipment_kpi
WHERE month_start = '2026-09-01'
GROUP BY route_name
ORDER BY profit DESC;
