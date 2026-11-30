-- 11. Топ-3 клиента на каждом международном маршруте (2026)
-- Вопрос: кто основные заказчики загранперевозок — с ними обсуждаем долгосрочные контракты
-- Приёмы: CROSS APPLY с TOP (n) — «топ-N в группе»
USE TransLink;
SELECT r.route_name, t.client_name, t.shipments, t.revenue_mln
FROM dbo.routes r
CROSS APPLY (
    SELECT TOP (3) c.client_name,
           COUNT(*)                                 AS shipments,
           CAST(SUM(s.revenue) / 1e6 AS DECIMAL(8,2)) AS revenue_mln
    FROM dbo.shipments s
    JOIN dbo.clients c ON c.client_id = s.client_id
    WHERE s.route_id = r.route_id AND s.ship_date >= '2026-01-01'
    GROUP BY c.client_name
    ORDER BY SUM(s.revenue) DESC
) t
WHERE r.route_type = N'Международный'
ORDER BY r.route_name, t.revenue_mln DESC;
