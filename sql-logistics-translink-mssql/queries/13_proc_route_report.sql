-- 13. Хранимая процедура: отчёт по маршрутам за произвольный период
-- Вопрос: как дать диспетчерам отчёт без написания SQL?
-- Приёмы: CREATE OR ALTER PROCEDURE, параметры с значениями по умолчанию, проверка входных данных, THROW
USE TransLink;
GO
CREATE OR ALTER PROCEDURE dbo.usp_route_report
    @date_from  DATE,
    @date_to    DATE,
    @route_type NVARCHAR(20) = NULL          -- NULL = все маршруты
AS
BEGIN
    SET NOCOUNT ON;
    IF @date_from > @date_to
        THROW 50001, N'Дата начала больше даты окончания', 1;

    SELECT r.route_name, r.route_type,
           COUNT(*)                                                         AS shipments,
           CAST(SUM(s.revenue) / 1e6 AS DECIMAL(10,2))                      AS revenue_mln,
           CAST(100 * AVG(CAST(s.on_time AS DECIMAL(5,3))) AS DECIMAL(5,1)) AS otd_pct,
           CAST(100 * SUM(s.revenue - s.total_cost) / SUM(s.revenue) AS DECIMAL(5,1)) AS margin_pct
    FROM dbo.shipments s
    JOIN dbo.routes r ON r.route_id = s.route_id
    WHERE s.ship_date BETWEEN @date_from AND @date_to
      AND (@route_type IS NULL OR r.route_type = @route_type)
    GROUP BY r.route_name, r.route_type
    ORDER BY revenue_mln DESC;
END;
GO
-- Пример вызова: международные маршруты за третий квартал 2026
EXEC dbo.usp_route_report @date_from = '2026-07-01', @date_to = '2026-09-30', @route_type = N'Международный';
