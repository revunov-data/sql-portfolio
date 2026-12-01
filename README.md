# SQL portfolio — Mykhailo Revunov

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Six SQL projects on realistic synthetic business data: product and sales analytics, plus financial statements built from double-entry journal entries.

**Power BI portfolio:** [revunov-data.github.io](https://revunov-data.github.io/en/) — interactive dashboards for the same companies.

| # | Project | Business | DBMS | What's inside |
|---|---|---|---|---|
| 1 | [BudMarket — DIY retail analytics](sql-retail-budmarket-postgresql/README.md) | DIY hypermarket chain | PostgreSQL | Like-for-like growth, plan vs actual, ABC analysis, seasonality, inventory turnover · CTE, window functions, GROUPING SETS |
| 2 | [BetNova — retention, LTV, segmentation](sql-betting-betnova-postgresql/README.md) | Sports betting | PostgreSQL | Cohorts, LTV vs CAC, RFM, churn, bonus abuse · gaps-and-islands, NTILE, PERCENTILE_CONT |
| 3 | [TransLink — transport operations](sql-logistics-translink-mssql/README.md) | Logistics | MS SQL Server | On-time delivery, route profitability, delay streaks, fleet utilization · T-SQL, CROSS APPLY, PIVOT, recursive CTE, stored procedure |
| 4 | [Pokupai — e-commerce analytics](sql-ecommerce-pokupai-mysql/README.md) | Online store | MySQL 8 | Funnel, repeat purchases, market basket, discounts, returns · WITH ROLLUP, stored procedure |
| 5 | [TechnoDistribution — 3 financial statements](sql-finance-statements-postgresql/README.md) | Electronics distributor | PostgreSQL | P&L, balance sheet, cash flow (indirect + direct) from journal entries, budget vs actual, ratios |
| 6 | [AgroNiva — agri-holding financials](sql-finance-agroniva-mysql/README.md) | Agriculture | MySQL 8 | Seasonal P&L by crop, WIP → inventory → COGS, working capital, unit economics, FX scenarios |

Each folder contains: README (business questions, data schema, key findings) in English, Spanish, Ukrainian and Russian, `sql/` (schema and load scripts), `queries/` (analysis queries), `data/` (CSV). PostgreSQL projects also include `results/` with query output.

> All data is synthetic; companies are fictional.
