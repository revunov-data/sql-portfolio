# Online store "Pokupai": sales, funnel, basket and loyalty in SQL (MySQL)

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Portfolio project: e-commerce analytics for January 2024 — September 2026. Site funnel, repeat purchases and cohorts, ABC analysis, market basket analysis (support / confidence / lift), RFM, returns, discount effect, impact of delivery speed on loyalty.

**Stack:** MySQL 8.0 · CTE · window functions · WITH ROLLUP / GROUPING() · GROUP_CONCAT · EXISTS · stored procedure · views · LOAD DATA.

> Synthetic data: the store is fictional, amounts in UAH.

## Data

| Table | Rows | What's inside |
|---|---|---|
| `customers` | 14 000 | region, gender, birth year, acquisition channel |
| `products` | 240 | products in 8 categories: price, cost, brand |
| `orders` | 24 967 | order: date, status, device, discount, delivery date, payment |
| `order_items` | 47 496 | order items: quantity, discounted price, cost |
| `returns` | 1 210 | returns with reason and amount |
| `funnel_daily` | 9 994 | site funnel by day × device × traffic source |

```mermaid
erDiagram
    customers ||--o{ orders : customer_id
    orders ||--|{ order_items : order_id
    products ||--o{ order_items : product_id
    orders ||--o{ returns : order_id
```

## How to run

```bash
mysql -u root -p < sql/01_schema.sql
mysql --local-infile=1 -u root -p pokupai < sql/02_load.sql   # from the repository root; on the server SET GLOBAL local_infile = 1
mysql -u root -p pokupai < queries/06_market_basket.sql
```

## Queries and key findings

### 00. Data quality check

**Question:** are there orders without items, deliveries before the order, or sales below cost?  
**SQL techniques:** UNION ALL, NOT EXISTS, SUM(condition) — in MySQL a boolean expression sums as 0/1  
**Query:** [`queries/00_data_quality.sql`](queries/00_data_quality.sql)

> **Finding:** There are no orders without items and no deliveries before the order. But 2,047 items were sold below cost: these are 15–20% discounts on low-margin electronics (see query 09).

### 01. Monthly sales in 2026: orders, revenue, average order value, cancellation and return rates

**Question:** how is the store growing and how much do we lose on cancellations?  
**SQL techniques:** DATE_FORMAT, conditional aggregates (CASE), LAG  
**Query:** [`queries/01_monthly_sales.sql`](queries/01_monthly_sales.sql)

> **Finding:** Revenue is stable at 6.5–7.5M UAH per month, average order value about 7.3K UAH, margin 14–15%. Cancellations (5–7%) and returns (4–6%) together eat about 10% of orders.

### 02. Site funnel: sessions → product view → cart → checkout → order (2026)

**Question:** at which step and on which device do we lose customers?  
**SQL techniques:** step aggregates, step-to-step conversion, WITH ROLLUP for totals  
**Query:** [`queries/02_funnel_conversion.sql`](queries/02_funnel_conversion.sql)

> **Finding:** The app converts 2.2× better than the mobile site (4.0% vs 1.85%). The main loss on mobile is checkout: only 46% of those who start it complete the order. Simplifying mobile payment is the cheapest growth lever.

### 03. Repeat purchases: share of returning customers and time to second order by acquisition channel

**Question:** which channel brings loyal customers?  
**SQL techniques:** ROW_NUMBER per customer, LEAD for the next order date, DATEDIFF  
**Query:** [`queries/03_repeat_purchase.sql`](queries/03_repeat_purchase.sql)

> **Finding:** 39–44% of customers buy again, the second order comes on average after 80 days. Channels differ little; direct traffic is the best.

### 04. Quarterly cohorts: how many customers returned within 90, 180 and 365 days

**Question:** is retention of new customers improving over time?  
**SQL techniques:** cohort via CONCAT(YEAR, QUARTER), correlated EXISTS, conditional shares  
**Query:** [`queries/04_cohort_retention.sql`](queries/04_cohort_retention.sql)

> **Finding:** 90-day return rate is 27–31%, one-year return rate 41–45%; retention is stable from cohort to cohort. It is time to test a loyalty program to raise this bar.

### 05. ABC analysis of products by gross profit, 2026

**Question:** how many products make 80% of profit and which ones are the "tail"?  
**SQL techniques:** running total in a window, CASE, totals by class  
**Query:** [`queries/05_abc_products.sql`](queries/05_abc_products.sql)

> **Finding:** Half of the assortment (122 of 240 products) makes 80% of gross profit, while 53 class C products make only 5%. Candidates for delisting or repricing.

### 06. Market basket analysis: which categories are bought together (support, confidence, lift)

**Question:** what to show in the "Frequently bought together" block?  
**SQL techniques:** self-join of order items, association rule metrics, LIMIT  
**Query:** [`queries/06_market_basket.sql`](queries/06_market_basket.sql)

> **Finding:** More than half of the orders (53%) include several categories. The strongest pairs: kids + beauty (lift 2.0), kitchen + home (1.7), laptops + gadgets (1.6). This feeds the "Frequently bought together" block.

### 07. RFM segmentation of customers as of 30.09.2026

**Question:** who should get which email campaign?  
**SQL techniques:** NTILE(5), CASE segments, window shares  
**Query:** [`queries/07_rfm_segments.sql`](queries/07_rfm_segments.sql)

> **Finding:** Segments for campaigns: "At risk" — a reactivation discount, "Newcomers" — a welcome series, "Champions" — early access to promotions.

### 08. Returns: return rate by category, main reason and lost revenue

**Question:** where do returns hurt revenue the most and why?  
**SQL techniques:** two levels of aggregation, ROW_NUMBER for the main reason, LEFT JOIN  
**Query:** [`queries/08_returns_analysis.sql`](queries/08_returns_analysis.sql)

> **Finding:** Laptops and smartphones are returned in 5.6% of cases — twice as often as other categories — which is 5.1M UAH of returns. The main reason is "specifications did not fit": detailed product pages and model comparison are needed.

### 09. Discounts: how the discount size affects order value, margin and number of items

**Question:** do promotions pay off?  
**SQL techniques:** grouping by CASE buckets, order-level aggregates via a subquery  
**Query:** [`queries/09_discount_effect.sql`](queries/09_discount_effect.sql)

> **Finding:** A 15–20% discount lowers the order value by 18% and almost wipes out the margin (0.1% vs 17.6% without a discount), while the number of items per order does not grow. Large promotions in their current form do not pay off.

### 10. Delivery speed and loyalty: do customers come back after slow delivery?

**Question:** is it worth investing in faster delivery to the regions?  
**SQL techniques:** first purchase via ROW_NUMBER, DATEDIFF, EXISTS, grouping by region and speed  
**Query:** [`queries/10_delivery_speed_loyalty.sql`](queries/10_delivery_speed_loyalty.sql)

> **Finding:** After delivery in 1–2 days 47% of customers come back, after 4+ days — 35%. Faster delivery in the East and West directly drives repeat sales.

### 11. Top 3 products in each category by revenue, 2026

**Question:** what to put on category landing pages?  
**SQL techniques:** ROW_NUMBER() OVER (PARTITION BY ...), filtering by rank in a subquery  
**Query:** [`queries/11_top_products_per_category.sql`](queries/11_top_products_per_category.sql)

> **Finding:** Best sellers in each category — a ready list for storefronts and ad campaigns.

### 12. Revenue by category and year with subtotals (January–September)

**Question:** which categories grow faster than the store as a whole?  
**SQL techniques:** conditional aggregation by year, WITH ROLLUP, GROUPING()  
**Query:** [`queries/12_rollup_category_year.sql`](queries/12_rollup_category_year.sql)

> **Finding:** The store grew by 18%. The fastest growers are kids (+23%), beauty (+22%) and kitchen (+21%); the slowest is home goods (+14%).

### 13. First-purchase category and customer value over 12 months

**Question:** which category is the best entry point for new customers — where is advertising more profitable?  
**SQL techniques:** several CTEs, main order category via ROW_NUMBER, date intervals  
**Query:** [`queries/13_entry_category_ltv.sql`](queries/13_entry_category_ltv.sql)

> **Finding:** A customer acquired through laptops brings 3.5K UAH of gross profit per year — 2.6× more than one acquired through beauty (1.35K). Purchase frequency is the same for everyone (about 1.8 orders); the difference is in order value. Acquisition advertising is more profitable through electronics.

### 14. Stored procedure "customer card" for the support team

**Question:** how can an operator quickly see a customer's history by ID?  
**SQL techniques:** CREATE PROCEDURE, IN parameter, DELIMITER, multiple result sets, SIGNAL  
**Query:** [`queries/14_procedure_customer_card.sql`](queries/14_procedure_customer_card.sql)

> **Finding:** The procedure gives the operator the customer profile and the last 5 orders in one call. For a non-existent ID it returns a clear error.

## Repository structure

```
├── data/        CSV files (UTF-8)
├── sql/         01_schema.sql — tables, keys, indexes; 02_load.sql — load and the v_order_lines view
└── queries/     15 queries, including a stored procedure
```
