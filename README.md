# SQL portfolio — Mykhailo Revunov

Six SQL projects on realistic synthetic business data: product and sales analytics plus financial statements built from double-entry journal entries.
Шесть SQL-проектов на реалистичных синтетических данных: продуктовая и коммерческая аналитика и финансовая отчётность из журнала проводок.

**Power BI portfolio:** [revunov-data.github.io](https://revunov-data.github.io/) — interactive dashboards for the same companies.

| # | Project | Business | DBMS | What's inside |
|---|---|---|---|---|
| 1 | [BudMarket — DIY retail analytics](sql-retail-budmarket-postgresql/) | DIY hypermarket chain | PostgreSQL | Like-for-like growth, plan vs actual, ABC analysis, seasonality, inventory turnover · CTE, window functions, GROUPING SETS |
| 2 | [BetNova — retention, LTV, segmentation](sql-betting-betnova-postgresql/) | Sports betting | PostgreSQL | Cohorts, LTV vs CAC, RFM, churn, bonus abuse · gaps-and-islands, NTILE, PERCENTILE_CONT |
| 3 | [TransLink — transport operations](sql-logistics-translink-mssql/) | Logistics | MS SQL Server | On-time delivery, route profitability, delay streaks, fleet utilization · T-SQL, CROSS APPLY, PIVOT, recursive CTE, stored procedure |
| 4 | [Pokupai — e-commerce analytics](sql-ecommerce-pokupai-mysql/) | Online store | MySQL 8 | Funnel, repeat purchases, market basket, discounts, returns · WITH ROLLUP, stored procedure |
| 5 | [TechnoDistribution — 3 financial statements](sql-finance-statements-postgresql/) | Electronics distributor | PostgreSQL | P&L, balance sheet, cash flow (indirect + direct) from journal entries, budget vs actual, ratios |
| 6 | [AgroNiva — agri-holding financials](sql-finance-agroniva-mysql/) | Agriculture | MySQL 8 | Seasonal P&L by crop, WIP → inventory → COGS, working capital, unit economics, FX scenarios |

Each folder contains: `README.md` (business questions, data schema, key findings), `sql/` (schema and load scripts), `queries/` (analysis queries), `data/` (CSV). PostgreSQL projects also include `results/` with query output.

> All data is synthetic; companies are fictional. Documentation inside the projects is in Russian.
