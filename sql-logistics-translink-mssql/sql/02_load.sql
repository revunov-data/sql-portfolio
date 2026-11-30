/* Загрузка CSV через BULK INSERT (SQL Server 2017+, UTF-8).
   Запуск в режиме SQLCMD (SSMS: Query → SQLCMD Mode) или из консоли:
       sqlcmd -S localhost -E -i sql\02_load.sql -v DataPath="C:\projects\sql-logistics-translink\data"
   Путь — папка data на компьютере, где работает сам SQL Server. */
USE TransLink;
GO
BULK INSERT dbo.clients     FROM '$(DataPath)\clients.csv'     WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', FIELDQUOTE = '"');
BULK INSERT dbo.routes      FROM '$(DataPath)\routes.csv'      WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', FIELDQUOTE = '"');
BULK INSERT dbo.vehicles    FROM '$(DataPath)\vehicles.csv'    WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', FIELDQUOTE = '"');
-- в shipments есть вычисляемый столбец total_cost, поэтому грузим через промежуточное представление со списком столбцов
GO
CREATE OR ALTER VIEW dbo.shipments_load AS
SELECT shipment_id, ship_date, client_id, route_id, vehicle_id, service, weight_kg, distance_km, revenue, fuel_l,
       fuel_cost, driver_cost, other_cost, planned_delivery, actual_delivery, damaged, transit_hours, on_time
FROM dbo.shipments;
GO
BULK INSERT dbo.shipments_load FROM '$(DataPath)\shipments.csv' WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', FIELDQUOTE = '"');
BULK INSERT dbo.maintenance    FROM '$(DataPath)\maintenance.csv' WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', FIELDQUOTE = '"');
GO
DROP VIEW dbo.shipments_load;
SELECT 'shipments' AS tbl, COUNT(*) AS rows_loaded FROM dbo.shipments
UNION ALL SELECT 'maintenance', COUNT(*) FROM dbo.maintenance;
GO
