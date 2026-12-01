# TransLink: transport operations analytics in T-SQL (Microsoft SQL Server)

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Portfolio project: analysis of 36K shipments of a logistics company in 2025–2026. On-time delivery, route profitability, client concentration, fleet utilization, fuel overspend, repairs. The same data is used in my Power BI dashboard "TransLink".

**Stack:** Microsoft SQL Server 2017+ · T-SQL · CTE (including recursive) · window functions · CROSS APPLY · PIVOT · gaps-and-islands · computed columns · stored procedure · views.

> Synthetic data: the company is fictional, amounts in UAH.

## Data

| Table | Rows | What's inside |
|---|---|---|
| `shipments` | 36 347 | shipment: client, route, vehicle, weight, mileage, revenue, costs, planned/actual delivery |
| `routes` | 15 | routes with coordinates and type (domestic / international) |
| `vehicles` | 92 | fleet: type, payload, fuel rate, model year |
| `clients` | 20 | clients and industry |
| `maintenance` | 1 932 | repairs and downtime by vehicle and month |

```mermaid
erDiagram
    clients ||--o{ shipments : client_id
    routes ||--o{ shipments : route_id
    vehicles ||--o{ shipments : vehicle_id
    vehicles ||--o{ maintenance : vehicle_id
```

## How to run

1. Run `sql/01_schema.sql` in SSMS or Azure Data Studio: it creates the `TransLink` database and tables.
2. Load the data (SQLCMD mode, path to the `data` folder on the SQL Server machine):
   ```
   sqlcmd -S localhost -E -i sql\02_load.sql -v DataPath="C:\projects\sql-logistics-translink\data"
   ```
3. Run the queries from the `queries/` folder.

## Queries and key findings

### 00. Data quality check

**Question:** are there illogical dates, zero mileage or OTD flag mismatches?  
**SQL techniques:** UNION ALL, CAST, conditional aggregation SUM(CASE ...)  
**Query:** [`queries/00_data_quality.sql`](queries/00_data_quality.sql)

> **Finding:** The "on time" flag fully matches the dates and there is no overloading beyond payload capacity. The data is fit for analysis.

### 01. Monthly KPIs for 2026: shipments, revenue, OTD, margin, cost per km

**Question:** how does the company perform month over month?  
**SQL techniques:** DATEFROMPARTS, aggregates, CAST to DECIMAL, LAG for growth  
**Query:** [`queries/01_monthly_kpi.sql`](queries/01_monthly_kpi.sql)

> **Finding:** In 2026 trip margin grew from 13.6% in January to 16.1% in September. OTD rose from 91.9% to 95–96% from April onwards; cost per km is slowly growing (48.2 → 49.9 UAH).

### 02. On-time delivery (OTD) by route: worst routes and gap to the 95% target

**Question:** where are we late most often?  
**SQL techniques:** JOIN, RANK() OVER, CASE, HAVING  
**Query:** [`queries/02_otd_by_route.sql`](queries/02_otd_by_route.sql)

> **Finding:** All five international routes are below the 95% target (89–91%), all domestic ones are above 96%. The problem is systemic — borders and customs — not individual drivers.

### 03. Route profitability: margin, revenue and profit per km, quartile

**Question:** which routes feed the company and which run at break-even?  
**SQL techniques:** aggregates, NTILE(4), share of total via SUM() OVER ()  
**Query:** [`queries/03_route_profitability.sql`](queries/03_route_profitability.sql)

> **Finding:** Lviv → Rzeszow (margin 3.4%) and Lviv → Odesa (6.1%) run almost at break-even. Odesa → Bucharest with a 27% margin and 86M revenue is the main "breadwinner".

### 04. ABC analysis of clients by 2026 revenue and growth vs 2025 (January–September)

**Question:** whom does revenue depend on and who is growing?  
**SQL techniques:** cumulative share SUM() OVER (ORDER BY ... ROWS UNBOUNDED PRECEDING), conditional aggregation  
**Query:** [`queries/04_client_abc.sql`](queries/04_client_abc.sql)

> **Finding:** Five clients make 73% of revenue (class A); the largest is PharmaLux (23%). High concentration is a risk: losing one client would hit revenue noticeably.

### 05. Delays: how many days late, by route type and season

**Question:** are we late more often in winter? By how much?  
**SQL techniques:** DATEDIFF, CASE by month (season), AVG over a subset  
**Query:** [`queries/05_delay_analysis.sql`](queries/05_delay_analysis.sql)

> **Finding:** In winter the share of late deliveries rises to 13.7% on international routes and 6.5% on domestic ones. Winter delivery time standards should be reviewed.

### 06. Streaks of consecutive delays by client (islands problem)

**Question:** which clients had 3+ late deliveries in a row — they need a call from the account manager  
**SQL techniques:** difference of two ROW_NUMBERs to identify streaks (gaps-and-islands)  
**Query:** [`queries/06_late_streaks.sql`](queries/06_late_streaks.sql)

> **Finding:** In 2026, 5 clients had streaks of 3 late deliveries in a row, including key accounts PharmaLux and HydroSupply.

### 07. Fleet utilization by vehicle type: share of days a vehicle was on a trip (2026)

**Question:** do we have enough vehicles and where does equipment stand idle?  
**SQL techniques:** recursive CTE calendar, JOIN on a date range, COUNT(DISTINCT) vehicle-days  
**Query:** [`queries/07_fleet_utilization.sql`](queries/07_fleet_utilization.sql)

> **Finding:** Semi-trailers and reefers are 95–98% utilized: the fleet works at its limit and more vehicles are needed. 10 t trucks and vans are at about 70%, so there is spare capacity.

### 08. Fuel overspend: actual consumption L/100 km vs standard by vehicle

**Question:** which vehicles "drink" more than the standard — check equipment and drivers  
**SQL techniques:** aggregate by vehicle, comparison with the standard, TOP with ORDER BY, age calculation  
**Query:** [`queries/08_fuel_efficiency.sql`](queries/08_fuel_efficiency.sql)

> **Finding:** Average fuel overspend is about 4% above standard, the worst vehicles reach 6% (10 t trucks). The top overspenders are candidates for diagnostics.

### 09. Repair and downtime cost depending on vehicle age

**Question:** when is it more profitable to renew the fleet?  
**SQL techniques:** CROSS APPLY for a computed group, aggregates, cost per km  
**Query:** [`queries/09_maintenance_by_age.sql`](queries/09_maintenance_by_age.sql)

> **Finding:** Vehicles 8+ years old cost 2.6× more in repairs than new ones (367K vs 140K UAH) and stand idle 2.5× longer. An argument for a fleet renewal program.

### 10. Pivot: revenue by service and quarter (PIVOT operator)

**Question:** which services grow faster?  
**SQL techniques:** PIVOT, DATEPART(QUARTER), string concatenation  
**Query:** [`queries/10_pivot_service_quarter.sql`](queries/10_pivot_service_quarter.sql)

> **Finding:** FTL grows fastest: 60 → 80M UAH in Q3 vs last year. Express is growing too, but from a small base.

### 11. Top 3 clients on each international route (2026)

**Question:** who are the main customers for cross-border shipments — we discuss long-term contracts with them  
**SQL techniques:** CROSS APPLY with TOP (n) — "top N per group"  
**Query:** [`queries/11_top_clients_per_route.sql`](queries/11_top_clients_per_route.sql)

> **Finding:** For each international route — the three main customers. We discuss annual contracts and fixed rates with them.

### 12. Year-to-date revenue: 2026 vs 2025

**Question:** how far ahead of last year are we in each month?  
**SQL techniques:** running total SUM() OVER (PARTITION BY ... ORDER BY ... ROWS UNBOUNDED PRECEDING), self-join by month  
**Query:** [`queries/12_running_total.sql`](queries/12_running_total.sql)

> **Finding:** The lead over last year is widening: +16% in January, +24% year-to-date by September.

### 13. Stored procedure: route report for any period

**Question:** how to give dispatchers a report without writing SQL?  
**SQL techniques:** CREATE OR ALTER PROCEDURE, parameters with default values, input validation, THROW  
**Query:** [`queries/13_proc_route_report.sql`](queries/13_proc_route_report.sql)

> **Finding:** The procedure returns a route report for any period and validates the dates. A dispatcher just calls it with parameters.

### 14. Power BI view: shipment + dimensions + calculated fields

**Question:** how to give BI a flat table with ready metrics?  
**SQL techniques:** CREATE OR ALTER VIEW, JOIN of dimension tables, DATEDIFF, IIF  
**Query:** [`queries/14_view_for_powerbi.sql`](queries/14_view_for_powerbi.sql)

> **Finding:** A flat view for Power BI: dimensions are already joined, profit and delay are calculated.

## Repository structure

```
├── data/        CSV files (UTF-8)
├── sql/         01_schema.sql — database, tables, indexes; 02_load.sql — BULK INSERT
└── queries/     15 queries: analytics, procedure, BI view
```
