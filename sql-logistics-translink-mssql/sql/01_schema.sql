/* =====================================================================
   ТрансЛинк: база операционной аналитики перевозок (Microsoft SQL Server 2017+)
   ===================================================================== */
IF DB_ID(N'TransLink') IS NULL CREATE DATABASE TransLink;
GO
USE TransLink;
GO
DROP VIEW  IF EXISTS dbo.vw_shipment_kpi;
DROP TABLE IF EXISTS dbo.maintenance, dbo.shipments, dbo.vehicles, dbo.routes, dbo.clients;
GO

CREATE TABLE dbo.clients (
    client_id    VARCHAR(5)     NOT NULL PRIMARY KEY,
    client_name  NVARCHAR(100)  NOT NULL,
    industry     NVARCHAR(50)   NOT NULL
);

CREATE TABLE dbo.routes (
    route_id     VARCHAR(5)     NOT NULL PRIMARY KEY,
    origin       NVARCHAR(50)   NOT NULL,
    destination  NVARCHAR(50)   NOT NULL,
    route_name   NVARCHAR(120)  NOT NULL,
    distance_km  INT            NOT NULL,
    route_type   NVARCHAR(20)   NOT NULL CHECK (route_type IN (N'Внутренний', N'Международный')),
    origin_lat   DECIMAL(8,4)   NULL,
    origin_lon   DECIMAL(8,4)   NULL,
    dest_lat     DECIMAL(8,4)   NULL,
    dest_lon     DECIMAL(8,4)   NULL
);

CREATE TABLE dbo.vehicles (
    vehicle_id      VARCHAR(5)    NOT NULL PRIMARY KEY,
    vehicle_type    NVARCHAR(40)  NOT NULL,
    capacity_kg     INT           NOT NULL,
    fuel_norm_l100  DECIMAL(5,1)  NOT NULL,
    year_built      SMALLINT      NOT NULL,
    ownership       NVARCHAR(20)  NOT NULL
);

CREATE TABLE dbo.shipments (
    shipment_id       VARCHAR(10)    NOT NULL PRIMARY KEY,
    ship_date         DATE           NOT NULL,
    client_id         VARCHAR(5)     NOT NULL REFERENCES dbo.clients (client_id),
    route_id          VARCHAR(5)     NOT NULL REFERENCES dbo.routes (route_id),
    vehicle_id        VARCHAR(5)     NOT NULL REFERENCES dbo.vehicles (vehicle_id),
    service           NVARCHAR(40)   NOT NULL,
    weight_kg         DECIMAL(10,1)  NOT NULL,
    distance_km       DECIMAL(10,1)  NOT NULL,
    revenue           DECIMAL(14,2)  NOT NULL,
    fuel_l            DECIMAL(10,1)  NOT NULL,
    fuel_cost         DECIMAL(14,2)  NOT NULL,
    driver_cost       DECIMAL(14,2)  NOT NULL,
    other_cost        DECIMAL(14,2)  NOT NULL,
    planned_delivery  DATE           NOT NULL,
    actual_delivery   DATE           NOT NULL,
    damaged           BIT            NOT NULL,
    transit_hours     DECIMAL(6,1)   NOT NULL,
    on_time           BIT            NOT NULL,
    total_cost  AS (fuel_cost + driver_cost + other_cost) PERSISTED      -- вычисляемый столбец
);
CREATE INDEX ix_shipments_date   ON dbo.shipments (ship_date) INCLUDE (revenue, on_time);
CREATE INDEX ix_shipments_route  ON dbo.shipments (route_id, ship_date);
CREATE INDEX ix_shipments_client ON dbo.shipments (client_id, ship_date);

CREATE TABLE dbo.maintenance (
    [month]        DATE           NOT NULL,
    vehicle_id     VARCHAR(5)     NOT NULL REFERENCES dbo.vehicles (vehicle_id),
    repair_cost    DECIMAL(12,2)  NOT NULL,
    downtime_days  INT            NOT NULL,
    CONSTRAINT pk_maintenance PRIMARY KEY ([month], vehicle_id)
);
GO
