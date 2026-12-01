# TechnoDistribution: three financial statements from journal entries in SQL (PostgreSQL)

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Portfolio project: I build the income statement, balance sheet and cash flow statement (indirect and direct methods) from a journal of entries, the way a real accounting system does. The statements reconcile with each other: the balance sheet balances every month and the change in cash in the cash flow matches the account balance.

**Stack:** PostgreSQL 16 · double-entry bookkeeping · chart of accounts mapped to statement lines · CTE · FILTER · GROUPING SETS · LATERAL (VALUES) for unpivoting · window functions (LTM) · views.

> Synthetic data: a wholesale electronics distributor (fictional), January 2024 — September 2026, amounts in UAH. Corporate income tax rate — 18%.

## How the model works

```mermaid
flowchart LR
    COA[chart_of_accounts<br/>accounts + mapping] --> V[v_account_month<br/>account movements]
    JE[journal_entries] --> V
    JL[journal_lines<br/>debit / credit] --> V
    V --> PL[v_pnl_month<br/>P&L]
    V --> BS[v_balance_month<br/>balance sheet]
    PL --> BS
    JL --> CF[Cash Flow<br/>indirect and direct]
    BUD[budget_pnl] --> PF[plan vs actual]
    PL --> PF
```

- **Chart of accounts** (22 accounts) includes the mapping: which statement (`BS` / `PL`) and line each account goes to.
- **Journal** — 529 entries and 1,068 lines. Opening balances, sales, purchases, payroll (accrual and payment), rent via prepaid expenses, depreciation, loan and interest, tax, dividends.
- **Balance sheet** — cumulative balances of balance sheet accounts. Retained earnings = account 3100 + cumulative P&L result (income and expense accounts are not closed, as in management reporting).
- **Cash flow, indirect method** — net profit adjusted for non-cash items and changes in working capital. **Direct method** — cash entries classified by the corresponding account.

## How to run

```bash
createdb technodistr
psql -d technodistr -f sql/01_schema.sql
psql -d technodistr -f sql/02_load.sql        # from the repository root
psql -d technodistr -f sql/03_core_views.sql
psql -d technodistr -f queries/05_cash_flow_indirect.sql
```

## Statements and findings

Amounts in millions of UAH.

### 00. Accounting integrity check

**Question:** are all entries balanced and does the balance sheet equation hold every month?  
**SQL techniques:** HAVING to find unbalanced entries, checking "Assets = Liabilities + Equity" for all months  
**Query:** [`queries/00_integrity_checks.sql`](queries/00_integrity_checks.sql)

| check_name | result |
|---|---|
| Unbalanced entries | 0 |
| Trial balance (debit − credit) | 0.00 |
| Months where Assets ≠ Liabilities + Equity | 0 |
| Journal entries | 529 |

> **Finding:** All 529 entries are balanced, and "Assets = Liabilities + Equity" holds at the end of each of the 33 months.

### 01. Trial balance for January–September 2026

**Question:** what are the balances and movements of each account for the period?  
**SQL techniques:** conditional aggregation by date (FILTER), balances in the account's natural sign, total row via GROUPING SETS  
**Query:** [`queries/01_trial_balance.sql`](queries/01_trial_balance.sql)

| account | account_name | open_debit_mln | open_credit_mln | turnover_debit_mln | turnover_credit_mln | close_debit_mln | close_credit_mln |
|---|---|---|---|---|---|---|---|
| 1010 | Cash | 44.22 | 0.00 | 924.37 | 923.35 | 45.24 | 0.00 |
| 1100 | Trade receivables | 99.24 | 0.00 | 924.35 | 924.37 | 99.23 | 0.00 |
| 1200 | Inventory | 124.07 | 0.00 | 690.79 | 691.58 | 123.27 | 0.00 |
| 1300 | Prepaid expenses | 2.40 | 0.00 | 25.19 | 25.19 | 2.40 | 0.00 |
| 1500 | Fixed assets (gross) | 96.81 | 0.00 | 9.79 | 0.00 | 106.60 | 0.00 |
| 1590 | Accumulated depreciation | 0.00 | 40.72 | 0.00 | 9.51 | 0.00 | 50.23 |
| 2100 | Trade payables | 0.00 | 89.12 | 706.20 | 690.79 | 0.00 | 73.71 |
| 2200 | Salaries payable | 0.00 | 6.66 | 60.73 | 61.36 | 0.00 | 7.30 |
| 2300 | Income tax payable | 0.00 | 4.91 | 14.25 | 13.14 | 0.00 | 3.80 |
| 2500 | Bank loan | 0.00 | 49.00 | 13.50 | 0.00 | 0.00 | 35.50 |
| 3000 | Share capital | 0.00 | 25.00 | 0.00 | 0.00 | 0.00 | 25.00 |
| 3100 | Retained earnings of prior years | 0.00 | 32.80 | 30.00 | 0.00 | 0.00 | 2.80 |
| 4000 | Sales revenue | 0.00 | 2157.99 | 0.00 | 924.35 | 0.00 | 3082.35 |
| 5000 | Cost of goods sold | 1637.70 | 0.00 | 691.58 | 0.00 | 2329.29 | 0.00 |
| 6100 | Salaries and related charges | 143.55 | 0.00 | 61.36 | 0.00 | 204.91 | 0.00 |
| 6200 | Warehouse and office rent | 59.90 | 0.00 | 25.19 | 0.00 | 85.10 | 0.00 |
| 6300 | Marketing | 39.09 | 0.00 | 17.02 | 0.00 | 56.11 | 0.00 |
| 6400 | Logistics and delivery | 66.98 | 0.00 | 28.91 | 0.00 | 95.90 | 0.00 |
| 6500 | Other operating expenses | 30.48 | 0.00 | 12.60 | 0.00 | 43.08 | 0.00 |
| 6600 | Depreciation | 19.72 | 0.00 | 9.51 | 0.00 | 29.23 | 0.00 |
| 7100 | Interest expense | 16.01 | 0.00 | 5.16 | 0.00 | 21.17 | 0.00 |
| 8000 | Income tax | 26.02 | 0.00 | 13.14 | 0.00 | 39.16 | 0.00 |
| TOTAL | Share capital | 2406.20 | 2406.20 | 4263.65 | 4263.65 | 3280.68 | 3280.68 |

> **Finding:** Debit and credit totals of the trial balance are equal in pairs. This is the standard first check before building financial statements.

### 02. Income statement: 2024, 2025, 9M 2025 and 9M 2026

**Question:** how did revenue, margin, EBITDA and net profit change?  
**SQL techniques:** aggregates by period, unpivoting columns to rows via CROSS JOIN LATERAL (VALUES ...)  
**Query:** [`queries/02_pnl_annual.sql`](queries/02_pnl_annual.sql)

| line | fy2024 | fy2025 | m9_2025 | m9_2026 | change_pct |
|---|---|---|---|---|---|
| Revenue | 997.9 | 1160.1 | 785.4 | 924.4 | 17.7 |
| Cost of sales | -754.7 | -883.0 | -598.7 | -691.6 | 15.5 |
| Gross profit | 243.2 | 277.1 | 186.7 | 232.8 | 24.7 |
| Operating expenses | -158.8 | -181.2 | -130.9 | -145.1 | 10.8 |
| EBITDA | 84.4 | 95.9 | 55.8 | 87.7 | 57.2 |
| Depreciation | -8.7 | -11.0 | -8.0 | -9.5 | 19.5 |
| Operating profit (EBIT) | 75.7 | 84.9 | 47.8 | 78.2 | 63.5 |
| Interest expense | -8.3 | -7.7 | -5.7 | -5.2 | -8.7 |
| Profit before tax | 67.4 | 77.1 | 42.2 | 73.0 | 73.2 |
| Income tax | -12.1 | -13.9 | -7.6 | -13.1 | 73.2 |
| Net profit | 55.3 | 63.3 | 34.6 | 59.9 | 73.2 |
| Gross margin, % | 24.4 | 23.9 | 23.8 | 25.2 |  |
| EBITDA margin, % | 8.5 | 8.3 | 7.1 | 9.5 |  |
| Net margin, % | 5.5 | 5.5 | 4.4 | 6.5 |  |

> **Finding:** In 9M 2026 revenue grew by 17.7% and EBITDA by 57%. Growth came from the recovery of gross margin (23.8% → 25.2%) with slower expense growth (+10.8%). Net margin is 6.5% vs 4.4%.

### 03. P&L plan vs actual by month in 2026 and year-to-date

**Question:** where is the company behind budget — in revenue or in expenses?  
**SQL techniques:** JOIN of actuals with budget, running total SUM() OVER (ORDER BY ...)  
**Query:** [`queries/03_budget_vs_actual.sql`](queries/03_budget_vs_actual.sql)

| month | revenue_mln | budget_revenue_mln | revenue_var_pct | ebitda_mln | budget_ebitda_mln | ebitda_ytd_mln | ebitda_ytd_var_pct |
|---|---|---|---|---|---|---|---|
| 2026-01 | 78.6 | 87.4 | -10.0 | 4.7 | 6.6 | 4.7 | -29.7 |
| 2026-02 | 84.7 | 93.0 | -9.0 | 5.8 | 7.7 | 10.4 | -27.4 |
| 2026-03 | 102.2 | 106.6 | -4.1 | 10.0 | 10.3 | 20.5 | -17.1 |
| 2026-04 | 110.7 | 111.5 | -0.7 | 12.4 | 11.3 | 32.8 | -8.6 |
| 2026-05 | 101.8 | 113.2 | -10.1 | 9.9 | 11.5 | 42.7 | -10.0 |
| 2026-06 | 106.9 | 115.0 | -7.0 | 9.8 | 11.8 | 52.6 | -11.3 |
| 2026-07 | 106.5 | 116.7 | -8.8 | 10.8 | 12.1 | 63.4 | -11.2 |
| 2026-08 | 111.7 | 120.9 | -7.6 | 10.7 | 12.9 | 74.1 | -12.1 |
| 2026-09 | 121.2 | 130.0 | -6.7 | 13.6 | 14.6 | 87.7 | -11.3 |

> **Finding:** Revenue is 4–10% below budget every month, and year-to-date EBITDA by September is 11% below plan. The gap comes from revenue, not expenses: the budget assumed +20% growth per year, actual growth is about 17%.

### 04. Balance sheet as of 31.12.2024, 31.12.2025 and 30.09.2026

**Question:** how did assets, debt and equity change? Does the balance sheet balance?  
**SQL techniques:** pivot by date via FILTER, sections and totals via GROUPING SETS, control row, ordering by statement line order  
**Query:** [`queries/04_balance_sheet.sql`](queries/04_balance_sheet.sql)

| section | line | at_2024_12_31 | at_2025_12_31 | at_2026_09_30 |
|---|---|---|---|---|
| 1. ASSETS | Cash | 29.4 | 44.2 | 45.2 |
| 1. ASSETS | Accounts receivable | 87.6 | 99.2 | 99.2 |
| 1. ASSETS | Inventory | 103.1 | 124.1 | 123.3 |
| 1. ASSETS | Prepaid expenses | 2.4 | 2.4 | 2.4 |
| 1. ASSETS | Fixed assets (net) | 44.4 | 56.1 | 56.4 |
| 1. ASSETS | Total assets | 266.9 | 326.0 | 326.5 |
| 2. LIABILITIES | Accounts payable | 72.3 | 89.1 | 73.7 |
| 2. LIABILITIES | Salaries payable | 5.7 | 6.7 | 7.3 |
| 2. LIABILITIES | Income tax payable | 3.8 | 4.9 | 3.8 |
| 2. LIABILITIES | Bank loan | 42.0 | 49.0 | 35.5 |
| 2. LIABILITIES | Total liabilities | 123.8 | 149.7 | 120.3 |
| 3. EQUITY | Share capital | 25.0 | 25.0 | 25.0 |
| 3. EQUITY | Retained earnings | 118.1 | 151.3 | 181.2 |
| 3. EQUITY | Total equity | 143.1 | 176.3 | 206.2 |
| 4. CONTROL | Assets − (Liabilities + Equity) | 0.0 | 0.0 | 0.0 |

> **Finding:** Equity grew from 143 to 206M UAH, while the loan fell to 35.5M. The company finances growth mainly from profit.

### 05. Cash flow statement, indirect method (2024, 2025, 9M 2026)

**Question:** why does cash grow more slowly than profit? Where does the cash go?  
**SQL techniques:** account movements for the period from the journal (excluding opening balances), building CFO/CFI/CFF, reconciliation with the change in cash  
**Query:** [`queries/05_cash_flow_indirect.sql`](queries/05_cash_flow_indirect.sql)

| line | fy2024 | fy2025 | m9_2026 |
|---|---|---|---|
| Net profit | 55.3 | 63.3 | 59.9 |
| + Depreciation | 8.7 | 11.0 | 9.5 |
| − Increase in receivables | -15.6 | -11.7 | 0.0 |
| − Increase in inventory | -7.1 | -21.0 | 0.8 |
| − Increase in prepaid expenses | 0.0 | 0.0 | 0.0 |
| + Increase in payables and other liabilities | 15.7 | 18.9 | -15.9 |
| CASH FLOW FROM OPERATING ACTIVITIES | 57.1 | 60.5 | 54.3 |
| Capital expenditure | -10.2 | -22.6 | -9.8 |
| CASH FLOW FROM INVESTING ACTIVITIES | -10.2 | -22.6 | -9.8 |
| Loan drawdown (repayment) | -18.0 | 7.0 | -13.5 |
| Dividends paid | -18.0 | -30.0 | -30.0 |
| CASH FLOW FROM FINANCING ACTIVITIES | -36.0 | -23.0 | -43.5 |
| NET CHANGE IN CASH (CFO + CFI + CFF) | 10.9 | 14.8 | 1.0 |
| Change in balance of account 1010 (control) | 10.9 | 14.8 | 1.0 |
| Difference | 0.0 | 0.0 | 0.0 |

> **Finding:** In 2025 the growth of inventory (+21M) and receivables (+11.7M) absorbed more than half of net profit, partly offset by growth in payables (+18.9M). In 2026 working capital stopped growing, but cash barely increased (+1M): 30M went to dividends and 13.5M to loan repayment. The reconciliation with the cash balance matches to the kopeck.

### 06. Cash flow, direct method: receipts and payments by item + reconciliation with the indirect method

**Question:** what exactly do receipts and payments consist of?  
**SQL techniques:** self-join of lines within one entry (cash line × corresponding account), CASE classification of items  
**Query:** [`queries/06_cash_flow_direct.sql`](queries/06_cash_flow_direct.sql)

| cash_item | fy2024 | fy2025 | m9_2026 |
|---|---|---|---|
| 1. Receipts from customers | 982.3 | 1148.4 | 924.4 |
| 2. Payments to suppliers | -747.5 | -887.1 | -706.2 |
| 3. Salaries paid | -67.9 | -75.1 | -60.7 |
| 4. Rent | -28.8 | -31.1 | -25.2 |
| 5. Other operating payments | -62.5 | -74.0 | -58.5 |
| 6. Income tax | -10.2 | -12.8 | -14.3 |
| 7. Loan interest | -8.3 | -7.7 | -5.2 |
| 8. Capital expenditure | -10.2 | -22.6 | -9.8 |
| 9. Loan: drawdown and repayment | -18.0 | 7.0 | -13.5 |
| 10. Dividends | -18.0 | -30.0 | -30.0 |
| TOTAL change in cash | 10.9 | 14.8 | 1.0 |

> **Finding:** The direct method gives the same change in cash as the indirect one: 10.9 / 14.8 / 1.0M UAH. The sum of operating items (1–7) matches CFO from query 05.

### 07. Quarterly financial ratios: liquidity, debt, profitability, turnover

**Question:** how stable and efficient is the company, and where are the ratios heading?  
**SQL techniques:** last-12-months (LTM) figures via a window frame, balance sheet pivot by line, NULLIF  
**Query:** [`queries/07_financial_ratios.sql`](queries/07_financial_ratios.sql)

| quarter | current_ratio | quick_ratio | debt_to_equity | net_debt_to_ebitda | roe_ltm_pct | dso_days | dio_days | dpo_days | cash_conversion_cycle_days |
|---|---|---|---|---|---|---|---|---|---|
| 2024-Q4 | 2.69 | 1.43 | 0.29 | 0.15 | 38.6 | 32 | 50 | 35 | 47 |
| 2025-Q1 | 3.49 | 1.99 | 0.25 | -0.11 | 37.5 | 22 | 39 | 22 | 39 |
| 2025-Q2 | 3.56 | 2.15 | 0.36 | -0.10 | 35.9 | 23 | 40 | 24 | 39 |
| 2025-Q3 | 2.84 | 1.54 | 0.36 | 0.17 | 39.2 | 26 | 43 | 30 | 40 |
| 2025-Q4 | 2.66 | 1.42 | 0.28 | 0.05 | 35.9 | 31 | 51 | 37 | 46 |
| 2026-Q1 | 3.49 | 2.05 | 0.24 | -0.17 | 36.6 | 25 | 40 | 24 | 41 |
| 2026-Q2 | 3.65 | 2.17 | 0.19 | -0.24 | 37.2 | 26 | 42 | 25 | 44 |
| 2026-Q3 | 3.16 | 1.70 | 0.17 | -0.08 | 42.9 | 28 | 46 | 28 | 46 |

> **Finding:** Liquidity is high (current ratio about 3), net debt to EBITDA is around zero, return on equity is 36–43%. The cash conversion cycle is 39–47 days and lengthens in Q4 because of seasonal inventory.

### 08. Power BI data marts: monthly P&L, balance sheet and cash flow in "long" format

**Question:** how to connect the three statements to BI so that the logic stays in the database and is not duplicated in DAX?  
**SQL techniques:** CREATE VIEW, UNION ALL, "long" format (period × line × value), window LAG for balance sheet changes  
**Query:** [`queries/08_views_for_powerbi.sql`](queries/08_views_for_powerbi.sql)

| year | ebitda_mln |
|---|---|
| 2024 | 84.4 |
| 2025 | 95.9 |
| 2026 | 87.7 |

> **Finding:** Three data marts in "long" format connect to Power BI directly. The reporting logic stays in the database; DAX is needed only for visualization.

## Repository structure

```
├── data/        chart of accounts, journal, budget (CSV)
├── sql/         01_schema.sql, 02_load.sql, 03_core_views.sql — core views
├── queries/     9 queries: controls, trial balance, P&L, plan vs actual, balance sheet, cash flow (2 methods), ratios, BI data marts
└── results/     results in CSV
```
