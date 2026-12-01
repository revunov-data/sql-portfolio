# DIY hypermarket chain "BudMarket" analytics in SQL (PostgreSQL)

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Portfolio project: I answer the questions of the owner of a building-materials hypermarket chain with SQL queries on the 2025–2026 sales database. The same data is used in my Power BI dashboard "BudMarket".

**Stack:** PostgreSQL 16 · CTE · window functions · GROUPING SETS / ROLLUP · FILTER · PERCENTILE_CONT · views and materialized views.

> Synthetic data: the company is fictional, the numbers are generated to be realistic for the Ukrainian market, amounts in UAH.

## Data

| Table | Rows | What's inside |
|---|---|---|
| `stores` | 14 | stores: format, area, opening date, region |
| `categories` | 10 | product categories |
| `sales_daily` | 85 250 | revenue, cost of sales, units, online by store × category × day |
| `traffic_daily` | 8 525 | receipts and visitors by store × day |
| `sales_plan` | 281 | revenue plan by store × month |
| `stock_month_end` | 2 940 | month-end inventory |

```mermaid
erDiagram
    stores ||--o{ sales_daily : store_id
    categories ||--o{ sales_daily : category_id
    stores ||--o{ traffic_daily : store_id
    stores ||--o{ sales_plan : store_id
    stores ||--o{ stock_month_end : store_id
    categories ||--o{ stock_month_end : category_id
```

## How to run

```bash
createdb budmarket
psql -d budmarket -f sql/01_schema.sql
psql -d budmarket -f sql/02_load.sql      # run from the repository root
psql -d budmarket -f queries/01_kpi_by_year.sql
```

The results of all queries are saved in the [`results/`](results/) folder.

## Queries and findings

### 00. Data quality check before analysis

**Question:** is the data complete, are there gaps or anomalies?  
**SQL techniques:** UNION ALL, aggregates, NOT EXISTS  
**Query:** [`queries/00_data_quality.sql`](queries/00_data_quality.sql)

| check_name | result |
|---|---|
| More receipts than visitors (days) | 0 |
| Sales rows | 85250 |
| Online above revenue (rows) | 0 |
| Sales days without traffic | 0 |
| Sales period | 2025-01-01 — 2026-09-30 |
| Negative margin (rows) | 0 |

### 01. Chain KPIs by year (January–September, comparable period)

**Question:** how did revenue, margin, receipts and average ticket change?  
**SQL techniques:** CTE, JOIN of two aggregates, ROUND, NULLIF  
**Query:** [`queries/01_kpi_by_year.sql`](queries/01_kpi_by_year.sql)

| year | revenue_bn_uah | gross_margin_pct | receipts | avg_check_uah | conversion_pct | online_share_pct |
|---|---|---|---|---|---|---|
| 2025 | 21.30 | 28.2 | 14545830 | 1464 | 64.5 | 13.0 |
| 2026 | 26.55 | 28.5 | 17591243 | 1509 | 64.6 | 17.9 |

> **Finding:** 9-month revenue grew from 21.3 to 26.55bn UAH (+24.7%) with a stable 28.5% margin. Growth came from the number of receipts (+21%), not the average ticket (+3%). The online share grew from 13% to 17.9%.

### 02. Store ranking 2026 and share of chain revenue

**Question:** which stores make the revenue and what is their contribution?  
**SQL techniques:** window functions RANK and SUM() OVER (), cumulative share  
**Query:** [`queries/02_store_ranking.sql`](queries/02_store_ranking.sql)

| rnk | store_name | format | revenue_mln_uah | share_pct | cumulative_share_pct |
|---|---|---|---|---|---|
| 1 | Kyiv Pozniaky | Hypermarket XL | 3603.0 | 13.6 | 13.6 |
| 2 | Kyiv Obolon | Hypermarket XL | 3511.6 | 13.2 | 26.8 |
| 3 | Kyiv Teremky | Hypermarket XL | 2346.7 | 8.8 | 35.6 |
| 4 | Odesa | Hypermarket | 2225.6 | 8.4 | 44.0 |
| 5 | Dnipro | Hypermarket | 2083.7 | 7.8 | 51.9 |
| 6 | Lviv | Hypermarket | 2067.0 | 7.8 | 59.6 |
| 7 | Vinnytsia | Hypermarket | 1803.7 | 6.8 | 66.4 |
| 8 | Kharkiv | Hypermarket | 1658.0 | 6.2 | 72.7 |

_…showing the first 8 of 14 rows._

> **Finding:** Three Kyiv XL hypermarkets make 35.6% of chain revenue, and the top five stores make more than half.

### 03. Revenue growth vs last year by store and like-for-like

**Question:** who grows faster than the chain, and what is growth excluding new stores?  
**SQL techniques:** conditional aggregation (FILTER), CASE, total via GROUPING SETS  
**Query:** [`queries/03_yoy_lfl.sql`](queries/03_yoy_lfl.sql)

| store | store_type | rev_2025_mln | rev_2026_mln | growth_pct |
|---|---|---|---|---|
| Rivne | New | 242.1 | 1139.8 | 370.8 |
| Odesa | Like-for-like (LFL) | 1775.1 | 2225.6 | 25.4 |
| Vinnytsia | Like-for-like (LFL) | 1438.6 | 1803.7 | 25.4 |
| Ivano-Frankivsk | Like-for-like (LFL) | 1059.9 | 1320.0 | 24.5 |
| Kyiv Obolon | Like-for-like (LFL) | 2896.0 | 3511.6 | 21.3 |
| Kyiv Pozniaky | Like-for-like (LFL) | 3007.9 | 3603.0 | 19.8 |
| Lviv | Like-for-like (LFL) | 1801.7 | 2067.0 | 14.7 |
| Poltava | Like-for-like (LFL) | 1377.5 | 1576.4 | 14.4 |

_…showing the first 8 of 17 rows._

> **Finding:** Total growth is +24.7%, like-for-like (LFL) +16.2%: about a third of chain growth came from two stores opened in 2025. Without the LFL view growth would look better than it is.

### 04. Revenue plan achievement by store in 2026

**Question:** who misses the plan and for how many months in a row?  
**SQL techniques:** JOIN with a monthly aggregate, DATE_TRUNC, CASE, COUNT FILTER  
**Query:** [`queries/04_plan_vs_fact.sql`](queries/04_plan_vs_fact.sql)

| store_name | completion_pct | months_below_plan | status |
|---|---|---|---|
| Kyiv Teremky | 95.4 | 8 | Slightly behind |
| Odesa | 95.7 | 8 | Slightly behind |
| Cherkasy | 96.4 | 8 | Slightly behind |
| Zhytomyr | 96.4 | 6 | Slightly behind |
| Vinnytsia | 96.7 | 6 | Slightly behind |
| Kyiv Obolon | 96.9 | 6 | Slightly behind |
| Kharkiv | 97.0 | 9 | Slightly behind |
| Lviv | 97.4 | 4 | Slightly behind |

_…showing the first 8 of 14 rows._

> **Finding:** No store met the 2026 plan: achievement is 95–99%, with Kyiv Teremky and Odesa lagging the most. The plan is probably overstated by 2–4% — a topic for the CFO.

### 05. ABC analysis of categories by gross profit, 2026

**Question:** which categories make 80% of profit and which are the "tail"?  
**SQL techniques:** running total in a window, CASE for A/B/C classes  
**Query:** [`queries/05_category_abc.sql`](queries/05_category_abc.sql)

| category_name | revenue_mln | gross_profit_mln | margin_pct | cum_profit_share_pct | abc_class |
|---|---|---|---|---|---|
| Garden | 3796 | 1321 | 34.8 | 17.4 | A |
| Building materials | 5459 | 978 | 17.9 | 30.3 | A |
| Finishing materials | 3219 | 896 | 27.8 | 42.2 | A |
| Tools | 2385 | 759 | 31.8 | 52.2 | A |
| Furniture | 2013 | 741 | 36.8 | 62.0 | A |
| Decor and textiles | 1696 | 725 | 42.8 | 71.5 | A |
| Lighting and electrical | 1762 | 597 | 33.9 | 79.4 | A |
| Plumbing | 1982 | 572 | 28.9 | 87.0 | B |

_…showing the first 8 of 10 rows._

> **Finding:** "Garden" leads in gross profit thanks to a 35% margin. Building materials, with the highest revenue, make less profit because of an 18% margin. Home appliances (17%) fall into class B.

### 06. Weekly profile: average daily revenue by weekday and format (2026)

**Question:** how much stronger are weekends than weekdays — staff shifts are planned around this  
**SQL techniques:** EXTRACT(ISODOW), TO_CHAR, pivot via FILTER, index to the average  
**Query:** [`queries/06_weekday_format.sql`](queries/06_weekday_format.sql)

| format | mon_idx | wed_idx | fri_idx | sat_idx | sun_idx | avg_day_revenue_mln |
|---|---|---|---|---|---|---|
| Hypermarket | 83 | 83 | 105 | 138 | 125 | 39.6 |
| Hypermarket XL | 83 | 83 | 105 | 137 | 124 | 34.7 |
| Neighborhood store | 84 | 83 | 105 | 138 | 125 | 15.4 |

> **Finding:** Saturday is 37–38% above the average day, Monday and Wednesday 17% below. The profile is the same for all formats, so staff schedules can follow one template.

### 07. Category seasonality: share of each month in annual revenue (2025, full year)

**Question:** when do "Garden" and building materials peak — purchasing is planned around this  
**SQL techniques:** window with PARTITION BY, month pivot via FILTER  
**Query:** [`queries/07_seasonality.sql`](queries/07_seasonality.sql)

| category_name | jan | mar | apr | may | jul | nov | dec | peak_month |
|---|---|---|---|---|---|---|---|---|
| Garden | 1.7 | 10.5 | 16.3 | 19.1 | 9.8 | 3.0 | 2.6 | 5 |
| Decor and textiles | 6.3 | 6.8 | 6.5 | 7.1 | 7.2 | 11.5 | 18.5 | 12 |
| Kitchenware and home | 7.1 | 7.5 | 7.1 | 7.7 | 7.7 | 10.1 | 14.5 | 12 |
| Home appliances | 7.5 | 7.8 | 7.3 | 7.8 | 7.8 | 12.5 | 11.4 | 11 |
| Building materials | 4.3 | 7.5 | 9.5 | 10.9 | 10.3 | 8.6 | 5.7 | 5 |
| Lighting and electrical | 8.4 | 7.6 | 7.3 | 7.8 | 7.9 | 10.8 | 10.6 | 11 |
| Tools | 7.5 | 8.0 | 7.6 | 8.3 | 8.3 | 9.3 | 9.5 | 12 |
| Plumbing | 7.7 | 8.1 | 7.7 | 8.3 | 8.4 | 9.1 | 9.3 | 12 |

_…showing the first 8 of 10 rows._

> **Finding:** April–May accounts for 35% of annual "Garden" revenue; decor makes 18.5% of its revenue in December. Seasonal purchase orders should be placed 2–3 months ahead.

### 08. Daily chain revenue with a 7-day moving average (September 2026)

**Question:** what is the trend without weekend "noise"?  
**SQL techniques:** window frame ROWS BETWEEN 6 PRECEDING AND CURRENT ROW, LAG  
**Query:** [`queries/08_moving_average.sql`](queries/08_moving_average.sql)

| sale_date | dow | revenue_mln | ma7_mln | wow_pct |
|---|---|---|---|---|
| 2026-09-01 | Tue | 83.7 | 99.6 | 2.3 |
| 2026-09-02 | Wed | 79.0 | 99.2 | -3.5 |
| 2026-09-03 | Thu | 81.8 | 99.0 | -2.0 |
| 2026-09-04 | Fri | 100.8 | 98.8 | -1.1 |
| 2026-09-05 | Sat | 131.8 | 97.8 | -5.0 |
| 2026-09-06 | Sun | 120.2 | 97.3 | -2.8 |
| 2026-09-07 | Mon | 82.7 | 97.2 | -1.3 |
| 2026-09-08 | Tue | 81.2 | 96.8 | -3.0 |

_…showing the first 8 of 30 rows._

### 09. Best and worst month of each store in 2025

**Question:** how much does revenue differ between the peak and the weakest month?  
**SQL techniques:** ROW_NUMBER in two directions, conditional aggregation  
**Query:** [`queries/09_best_worst_month.sql`](queries/09_best_worst_month.sql)

| store_name | best_month | best_mln | worst_month | worst_mln | peak_to_low_ratio |
|---|---|---|---|---|---|
| Rivne | 2025-12 | 103 | 2025-05 | 32 | 3.21 |
| Ivano-Frankivsk | 2025-05 | 143 | 2025-02 | 85 | 1.68 |
| Kyiv Obolon | 2025-05 | 389 | 2025-02 | 233 | 1.67 |
| Vinnytsia | 2025-05 | 195 | 2025-02 | 117 | 1.67 |
| Zhytomyr | 2025-05 | 118 | 2025-02 | 71 | 1.65 |
| Odesa | 2025-05 | 236 | 2025-02 | 144 | 1.64 |
| Kyiv Pozniaky | 2025-05 | 403 | 2025-02 | 249 | 1.61 |
| Cherkasy | 2025-05 | 154 | 2025-02 | 96 | 1.60 |

_…showing the first 8 of 14 rows._

### 10. Inventory turnover by category at the end of September 2026

**Question:** where is cash "frozen" in stock?  
**SQL techniques:** JOIN of a stock snapshot with sales flow, division by days, CASE signal  
**Query:** [`queries/10_inventory_turnover.sql`](queries/10_inventory_turnover.sql)

| category_name | stock_mln | turnover_days | signal |
|---|---|---|---|
| Furniture | 328.5 | 69 | On track |
| Home appliances | 493.5 | 53 | On track |
| Lighting and electrical | 192.8 | 44 | On track |
| Kitchenware and home | 124.5 | 43 | On track |
| Finishing materials | 375.4 | 42 | On track |
| Tools | 257.0 | 41 | On track |
| Plumbing | 220.5 | 41 | On track |
| Garden | 261.0 | 35 | On track |

_…showing the first 8 of 10 rows._

> **Finding:** Furniture turns over the slowest (69 days) and holds 330M UAH of stock. Building materials turn over the fastest, their stock is about one month of sales.

### 11. Regions and formats: revenue per m², margin and growth with subtotals (ROLLUP)

**Question:** which regions use their sales area more efficiently?  
**SQL techniques:** store-level aggregate in a CTE, then GROUP BY ROLLUP and GROUPING()  
**Query:** [`queries/11_region_rollup.sql`](queries/11_region_rollup.sql)

| region | format | stores | rev_per_m2_ths_2026 | margin_pct_2026 | growth_pct |
|---|---|---|---|---|---|
| East | Hypermarket | 2 | 69.3 | 27.7 | 9.3 |
| East | — region total | 2 | 69.3 | 27.7 | 9.3 |
| West | Neighborhood store | 3 | 92.3 | 30.4 | 162.3 |
| West | Hypermarket | 1 | 62.6 | 26.0 | 14.7 |
| West | — region total | 4 | 78.3 | 28.7 | 76.6 |
| Kyiv | Hypermarket XL | 3 | 82.3 | 28.1 | 16.0 |
| Kyiv | — region total | 3 | 82.3 | 28.1 | 16.0 |
| Center | Neighborhood store | 2 | 102.8 | 29.1 | 13.4 |

_…showing the first 8 of 13 rows._

> **Finding:** Neighborhood stores in the West make 92K UAH per m² vs 63–72K for hypermarkets: the small format uses space more efficiently.

### 12. New store ramp-up to "mature" revenue

**Question:** how many months does a new store take to catch up with comparable stores on revenue per m²?  
**SQL techniques:** AGE / months since opening, comparison with the format average via a subquery  
**Query:** [`queries/12_new_store_rampup.sql`](queries/12_new_store_rampup.sql)

| store_name | month | months_open | rev_per_m2 | mature_avg_per_m2 | pct_of_mature |
|---|---|---|---|---|---|
| Rivne | 2025-05 | 0 | 2676 | 11343 | 24 |
| Rivne | 2025-06 | 1 | 4405 | 10385 | 42 |
| Rivne | 2025-07 | 2 | 4344 | 10005 | 43 |
| Rivne | 2025-08 | 3 | 4258 | 10148 | 42 |
| Rivne | 2025-09 | 4 | 4493 | 9330 | 48 |
| Rivne | 2025-10 | 5 | 5821 | 9248 | 63 |
| Rivne | 2025-11 | 6 | 7455 | 10078 | 74 |
| Rivne | 2025-12 | 7 | 8597 | 10089 | 85 |

_…showing the first 8 of 29 rows._

> **Finding:** Khmelnytskyi reached 100% of mature-store revenue by month 8 — a benchmark for the financial model of new openings.

### 13. Stores where gross margin fell 3 months in a row (2026)

**Question:** where do we need to look into discounts and purchase prices?  
**SQL techniques:** LAG over two steps, streak detection  
**Query:** [`queries/13_margin_decline_streak.sql`](queries/13_margin_decline_streak.sql)

| store_name | streak_end_month | margin_start_pct | margin_end_pct | change_pp |
|---|---|---|---|---|
| Lviv | 2026-03 | 27.1 | 25.9 | -1.16 |
| Khmelnytskyi | 2026-03 | 31.6 | 30.5 | -1.10 |
| Zhytomyr | 2026-07 | 30.7 | 29.6 | -1.04 |
| Rivne | 2026-07 | 29.5 | 28.5 | -1.01 |
| Kyiv Teremky | 2026-08 | 28.1 | 27.1 | -1.01 |
| Poltava | 2026-08 | 28.5 | 27.5 | -1.00 |
| Rivne | 2026-08 | 29.5 | 28.5 | -0.99 |
| Ivano-Frankivsk | 2026-08 | 31.8 | 30.8 | -0.97 |

_…showing the first 8 of 17 rows._

> **Finding:** Several stores had 3-month streaks of declining margin: about 1 pp down per streak. A reason to check promotions and purchase prices.

### 14. Store vs its format median: revenue per m² and quartile (2026)

**Question:** which stores lag behind the "norm" of their format in space productivity?  
**SQL techniques:** PERCENTILE_CONT (median), NTILE, JOIN to a format-level aggregate  
**Query:** [`queries/14_store_vs_format_median.sql`](queries/14_store_vs_format_median.sql)

| store_name | format | rev_per_m2 | format_median | vs_median_pct | margin_pct | network_quartile |
|---|---|---|---|---|---|---|
| Kyiv Teremky | Hypermarket XL | 67049 | 85786 | -21.8 | 27.6 | 4 |
| Zhytomyr | Hypermarket | 59965 | 69270 | -13.4 | 30.1 | 4 |
| Lviv | Hypermarket | 62637 | 69270 | -9.6 | 26.0 | 4 |
| Ivano-Frankivsk | Neighborhood store | 94283 | 100063 | -5.8 | 31.5 | 1 |
| Kharkiv | Hypermarket | 69083 | 69270 | -0.3 | 29.9 | 3 |
| Kyiv Pozniaky | Hypermarket XL | 85786 | 85786 | 0.0 | 25.9 | 2 |
| Cherkasy | Neighborhood store | 100063 | 100063 | 0.0 | 30.2 | 1 |
| Dnipro | Hypermarket | 69458 | 69270 | 0.3 | 25.9 | 3 |

_…showing the first 8 of 12 rows._

> **Finding:** Kyiv Teremky is 22% below its format median in revenue per m² — the main candidate for a re-layout or assortment review.

### 15. Views for connecting Power BI (data mart layer)

**Question:** how to give BI ready metrics without duplicating logic in DAX?  
**SQL techniques:** VIEW, MATERIALIZED VIEW, index on the data mart  
**Query:** [`queries/15_views_for_powerbi.sql`](queries/15_views_for_powerbi.sql)

| store_name | revenue_mln | receipts | avg_check | plan_pct |
|---|---|---|---|---|
| Kyiv Pozniaky | 394.9 | 209070 | 1889 | 100.6 |
| Kyiv Obolon | 386.4 | 202365 | 1910 | 104.0 |
| Kyiv Teremky | 245.6 | 130396 | 1883 | 94.1 |
| Odesa | 245.4 | 144321 | 1700 | 94.9 |
| Lviv | 223.1 | 133155 | 1675 | 103.0 |

> **Finding:** The data marts give Power BI ready monthly store metrics. The materialized view by category is refreshed with one command after loading.

## Repository structure

```
├── data/        CSV data files
├── sql/         01_schema.sql — tables and keys, 02_load.sql — load
├── queries/     16 analytical queries (00 — data quality check)
└── results/     query results in CSV
```
