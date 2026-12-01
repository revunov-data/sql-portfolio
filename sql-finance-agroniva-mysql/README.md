# AgroNiva: agri-holding financial statements in SQL (MySQL)

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Portfolio project: the finance module for the agri-holding from my Power BI dashboard "AgroNiva". The journal of entries is built from the company's operating data: field costs, harvest and sales contracts. SQL then builds the P&L, balance sheet and cash flow from it.

What makes agribusiness different and is shown in the project:
- **Harvest accounting cycle:** field costs accumulate in work in progress, become grain inventory at harvest, and are charged to cost of sales at average cost per tonne when sold.
- **Marketing year** (July–June) instead of the calendar year.
- **Segment P&L by crop:** the `crop` dimension in journal lines.
- **Harvest credit line** and working capital seasonality.
- **Unit economics:** cost per tonne and break-even yield.
- **FX scenario:** revenue in USD, costs in UAH.

**Stack:** MySQL 8.0 · recursive CTE in a view · window functions (running totals, LTM, MAX OVER) · WITH ROLLUP and GROUPING() · conditional aggregation · views.

> Synthetic data, fictional company. Amounts in UAH. Tax — Ukrainian single tax, group 4.

## Data

| Table | Rows | What's inside |
|---|---|---|
| `chart_of_accounts` | 16 | chart of accounts mapped to statement lines |
| `journal_entries` | 666 | journal entries: date, description, document |
| `journal_lines` | 1 339 | journal lines: account, debit, credit, crop |
| `sales_contracts` | 162 | sales: crop, channel, volume, USD price, FX rate |
| `harvest_results` | 20 | harvest by crop and year: area, gross harvest, costs |

```mermaid
flowchart LR
    F[Field costs] -->|Dr 1250 Cr 2100| WIP[Work in<br/>progress]
    WIP -->|harvest: Dr 1210 Cr 1250| FG[Grain in storage]
    FG -->|sale: Dr 5000 Cr 1210| COGS[Cost of sales]
    S[Sales contracts] -->|Dr 1100 Cr 4000| REV[Revenue]
```

## How to run

```bash
mysql -u root -p < sql/01_schema.sql
mysql --local-infile=1 -u root -p agroniva_fin < sql/02_load.sql    # from the repository root
mysql -u root -p agroniva_fin < sql/03_core_views.sql
mysql -u root -p agroniva_fin < queries/04_cash_flow_by_season.sql
```

## Reports and key findings

### 00. Accounting controls: balanced entries and the balance sheet equation

**Question:** can we trust reports built on the journal?  
**SQL techniques:** HAVING, subqueries, conditional aggregation  
**Query:** [`queries/00_integrity_checks.sql`](queries/00_integrity_checks.sql)

> **Finding:** All entries are balanced, the balance sheet balances in each of the 33 months, and booked revenue matches contract revenue to the hryvnia.

### 01. P&L by marketing year (July–June) and July–September 2026 vs 2025

**Question:** how much does the company earn over a full agricultural cycle?  
**SQL techniques:** aggregation by season from a calendar view, unpivoting columns to rows via UNION ALL  
**Query:** [`queries/01_pnl_by_season.sql`](queries/01_pnl_by_season.sql)

> **Finding:** Season 2025/26 is much stronger than 2024/25: revenue 1,342 vs 1,064M UAH, gross margin 33% vs 22%, net profit 328 vs 119M. The reason is the 2024 drought: the cost per tonne of the 2024 harvest was high. The first quarter of season 2026/27 is weaker than last year (revenue 306 vs 346M).

### 02. Segment P&L: revenue, cost of sales and gross margin by crop and season

**Question:** which crops make money and which are sold almost at cost?  
**SQL techniques:** analytical dimension in journal lines (crop), conditional aggregation by account and season, share of total  
**Query:** [`queries/02_segment_pnl_by_crop.sql`](queries/02_segment_pnl_by_crop.sql)

> **Finding:** In season 2024/25 corn was sold at a loss (margin −2%) because of the drought. In 2025/26 rapeseed leads: 164M gross profit at a 46% margin. Wheat has the lowest margin (22–25%).

### 03. Balance sheet on five dates: agribusiness seasonality

**Question:** how do inventory, crops in the field and debt change during the year?  
**SQL techniques:** pivot by date via conditional aggregation, section totals via WITH ROLLUP, control row  
**Query:** [`queries/03_balance_sheet_seasonal.sql`](queries/03_balance_sheet_seasonal.sql)

> **Finding:** The balance sheet "breathes" with the season. By June 30 cash is squeezed, crops in the field (work in progress) are about 800M, payables to suppliers 240–250M. By December 31 the harvest is in storage (370–475M) and cash is 220–250M. Agri-holding balance sheets on different dates cannot be compared without accounting for the season.

### 04. Cash flow (indirect method) for seasons 2024/25 and 2025/26

**Question:** why does a profitable farm live on a credit line?  
**SQL techniques:** account movements for the period from the journal, building CFO/CFI/CFF via UNION ALL, reconciliation with the change in cash  
**Query:** [`queries/04_cash_flow_by_season.sql`](queries/04_cash_flow_by_season.sql)

> **Finding:** In 2024/25, with a profit of 119M, cash fell by 85M: 75M went into crops in the field, 66M into machinery and 110M into dividends. In 2025/26 operating cash flow rose to 251M and cash grew by 107M. The reconciliation with the balance of account 1010 matches.

### 05. Seasonality: cash, credit line and working capital (grain + crops in the field) at each month-end

**Question:** when does financing need peak and is the credit line limit enough?  
**SQL techniques:** pivot by balance sheet lines, window MAX/MIN by season, peak flag  
**Query:** [`queries/05_working_capital_seasonality.sql`](queries/05_working_capital_seasonality.sql)

> **Finding:** Debt peaks in July–September, before harvest, when all costs are in the field and the crop is not yet sold. The minimum cash balance is 20M (August 2025): the safety margin is small, so the credit line limit should be kept with a reserve.

### 06. Crop unit economics: cost per tonne and per hectare vs selling price, break-even yield

**Question:** which crops are worth sowing at current prices and what yield is needed to break even?  
**SQL techniques:** JOIN of harvest with season sales, weighted average price, break-even calculation  
**Query:** [`queries/06_unit_economics.sql`](queries/06_unit_economics.sql)

> **Finding:** Corn from the 2024 harvest is loss-making: with a yield of 6.45 t/ha it needed 6.6 t/ha to break even. Oilseeds (rapeseed, sunflower) give the highest margin per tonne — 5.5–7.9K UAH — and break even at yields of only 1.6–2 t/ha.

### 07. FX scenario: how gross profit of season 2025/26 changes with the USD rate −10% / +10%

**Question:** how dependent is the business on the hryvnia? (revenue is tied to USD, costs are in UAH)  
**SQL techniques:** scenario table via UNION ALL, CROSS JOIN, revenue recalculation, totals via WITH ROLLUP  
**Query:** [`queries/07_fx_scenarios.sql`](queries/07_fx_scenarios.sql)

> **Finding:** Revenue is tied to the dollar while costs are already incurred in hryvnia, so a 10% change in the rate moves season gross profit by ±134M UAH (about 30%). Gross margin drops from 33% to 26% if the hryvnia strengthens by 10%.

### 08. Financial ratios at quarter-end: liquidity, leverage, profitability

**Question:** can the company survive a bad harvest year?  
**SQL techniques:** LTM sums with a ROWS 11 PRECEDING window frame, balance sheet pivot, NULLIF  
**Query:** [`queries/08_financial_ratios.sql`](queries/08_financial_ratios.sql)

> **Finding:** Leverage is low (net debt to EBITDA below 1) and interest is covered many times over. The company can survive another bad harvest year, but the dividend policy should be tied to the season's result.

### 09. Power BI data mart: P&L by crop and month + sample query

**Question:** how to give BI segment reporting in one table?  
**SQL techniques:** CREATE VIEW, conditional aggregation, COALESCE for "unallocated" costs  
**Query:** [`queries/09_views_for_powerbi.sql`](queries/09_views_for_powerbi.sql)

> **Finding:** A "crop × month" data mart for Power BI: revenue, cost of sales and overheads. Unallocated costs are kept in a separate row so as not to distort crop margins.

## Repository structure

```
├── data/        chart of accounts, journal, sales contracts, harvest results (CSV)
├── sql/         01_schema.sql, 02_load.sql, 03_core_views.sql — season calendar, P&L, balance sheet
└── queries/     10 queries: controls, P&L by season and crop, balance sheet, cash flow, seasonality, unit economics, FX scenario, ratios, data mart
```
