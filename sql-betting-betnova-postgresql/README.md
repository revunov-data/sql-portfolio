# BetNova: player retention, LTV and segmentation in SQL (PostgreSQL)

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Portfolio project: product analytics for a sports betting company based on player-level data. Cohorts, retention, LTV vs acquisition cost, RFM segmentation, churn, revenue concentration and bonus-abuse detection.

**Stack:** PostgreSQL 16 · CTE · window functions (NTILE, LAG, ROW_NUMBER) · cohort analysis · gaps-and-islands · PERCENTILE_CONT · views.

> Synthetic data: a sample of 15K players of the fictional company BetNova, January 2024 — September 2026, amounts in UAH.

## Glossary

| Term | Value |
|---|---|
| FTD | player's first time deposit |
| GGR | stakes minus payouts — gross gaming revenue |
| NGR | GGR minus bonuses |
| Hold | GGR / betting turnover, company margin |
| LTV | cumulative NGR per player over N months of lifetime |
| CAC | marketing spend per new depositor |

## Data

| Table | Rows | What's inside |
|---|---|---|
| `players` | 15 000 | registration, acquisition source, device, region, birth year |
| `bets_daily` | 175 962 | player's daily bets by sport and type (live/prematch) |
| `deposits` | 71 146 | account top-ups |
| `withdrawals` | 10 779 | withdrawals |
| `bonuses` | 12 103 | welcome bonuses, cashback, deposit bonuses |
| `marketing_spend` | 99 | acquisition spend by month and channel |

Helper views: `v_ftd` (first deposit) and `v_player_month` (player × month: turnover, GGR, NGR, deposits) — in [`sql/03_helper_views.sql`](sql/03_helper_views.sql).

```mermaid
erDiagram
    players ||--o{ bets_daily : player_id
    players ||--o{ deposits : player_id
    players ||--o{ withdrawals : player_id
    players ||--o{ bonuses : player_id
```

## How to run

```bash
createdb betnova
psql -d betnova -f sql/01_schema.sql
psql -d betnova -f sql/02_load.sql          # run from the repository root
psql -d betnova -f sql/03_helper_views.sql
psql -d betnova -f queries/03_cohort_retention.sql
```

## Queries and findings

### 00. Data quality check

**Question:** are the tables consistent with each other?  
**SQL techniques:** UNION ALL, NOT EXISTS, date comparison across tables  
**Query:** [`queries/00_data_quality.sql`](queries/00_data_quality.sql)

| check_name | result |
|---|---|
| Players | 15000 |
| Betting period | 2024-01-05 — 2026-09-30 |
| Bets before registration (rows) | 0 |
| Betting players without a single deposit | 0 |
| Payout > 10 × stake (rows) | 0 |
| Average hold, % | 6.16 |

> **Finding:** The data is consistent: there are no bets before registration and no betting players without a deposit. Average hold is 6.2%.

### 01. Monthly KPIs: active players (MAU), new depositors, turnover, GGR, NGR (2026)

**Question:** how do the player base and revenue grow month over month?  
**SQL techniques:** JOIN of several monthly aggregates, LAG for growth  
**Query:** [`queries/01_monthly_kpi.sql`](queries/01_monthly_kpi.sql)

| month | mau | new_depositors | stake_mln | ggr_ths | ngr_ths | mau_mom_pct |
|---|---|---|---|---|---|---|
| 2026-01 | 1230 | 302 | 17.43 | 1026 | 797 |  |
| 2026-02 | 1168 | 256 | 16.60 | 988 | 770 | -5.0 |
| 2026-03 | 1206 | 314 | 17.58 | 1092 | 848 | 3.3 |
| 2026-04 | 1255 | 292 | 17.85 | 1103 | 860 | 4.1 |
| 2026-05 | 1285 | 320 | 17.75 | 969 | 711 | 2.4 |
| 2026-06 | 1269 | 280 | 18.44 | 1314 | 1087 | -1.2 |
| 2026-07 | 1341 | 357 | 19.03 | 1244 | 950 | 5.7 |
| 2026-08 | 1371 | 321 | 19.77 | 1194 | 927 | 2.2 |

_…showing the first 8 of 9 rows._

> **Finding:** The active base grows slowly in 2026 (1.2–1.35K players per month); bonuses eat about 22% of GGR.

### 02. Registration-to-first-deposit (FTD) conversion and time to FTD by source

**Question:** which channel brings "real" players and how fast do they pay?  
**SQL techniques:** LEFT JOIN, COUNT/AVG with CASE, PERCENTILE_CONT for the median  
**Query:** [`queries/02_ftd_conversion.sql`](queries/02_ftd_conversion.sql)

| acquisition_source | registrations | depositors | conversion_pct | median_days_to_ftd | same_day_ftd_pct | avg_ftd_uah |
|---|---|---|---|---|---|---|
| Organic | 2339 | 1516 | 64.8 | 1 | 38.1 | 1347 |
| Search/SEO | 3986 | 2320 | 58.2 | 1 | 35.1 | 1345 |
| Affiliates | 5698 | 2708 | 47.5 | 1 | 36.2 | 1389 |
| Display ads | 2977 | 1199 | 40.3 | 1 | 36.1 | 1239 |

> **Finding:** Organic traffic converts to a deposit 1.6× better than display ads (65% vs 40%). More than a third of players deposit on the day they register.

### 03. Cohort retention: share of a cohort that placed a bet in month N after FTD

**Question:** how many players remain after 1, 3, 6 and 12 months?  
**SQL techniques:** cohort analysis, month difference via AGE, pivot via FILTER  
**Query:** [`queries/03_cohort_retention.sql`](queries/03_cohort_retention.sql)

| cohort | cohort_size | m1 | m2 | m3 | m6 | m12 |
|---|---|---|---|---|---|---|
| 2024-01 | 72 | 77.8 | 56.9 | 43.1 | 19.4 | 9.7 |
| 2024-04 | 136 | 72.8 | 52.2 | 39.0 | 25.0 | 5.9 |
| 2024-07 | 167 | 74.9 | 55.7 | 40.7 | 24.0 | 4.2 |
| 2024-10 | 220 | 69.1 | 48.2 | 38.2 | 27.3 | 5.5 |
| 2025-01 | 240 | 77.1 | 55.0 | 45.4 | 24.6 | 5.8 |
| 2025-04 | 234 | 76.1 | 55.1 | 40.6 | 20.1 | 8.1 |
| 2025-07 | 245 | 69.4 | 53.9 | 40.8 | 22.9 | 6.5 |

> **Finding:** About 70–78% of depositors remain after one month, about 40% after 3 months and 4–10% after a year. Retention is stable across cohorts, but the first three months are critical.

### 04. LTV by source: cumulative NGR per player over 3, 6 and 12 months

**Question:** how much money does a player from each channel bring?  
**SQL techniques:** CTE, accumulation via conditional sums, limiting to "mature" cohorts  
**Query:** [`queries/04_cohort_ltv.sql`](queries/04_cohort_ltv.sql)

| acquisition_source | ltv_3m | ltv_6m | ltv_12m |
|---|---|---|---|
| Organic | 1532 | 2532 | 3805 |
| Search/SEO | 1243 | 1850 | 2459 |
| Affiliates | 1280 | 1749 | 2088 |
| Display ads | 791 | 1336 | 1749 |

> **Finding:** An organic player brings 3.8K UAH of NGR in 12 months — almost twice as much as a player from affiliates (2.1K) or display ads (1.7K).

### 05. Customer acquisition cost (CAC) vs 12-month LTV by channel

**Question:** which channels pay back and which burn the budget?  
**SQL techniques:** combining three aggregates, LTV/CAC ratio, CASE-based assessment  
**Query:** [`queries/05_cac_payback.sql`](queries/05_cac_payback.sql)

| acquisition_source | ftd | cac_uah | ltv_12m_uah | ltv_to_cac | verdict |
|---|---|---|---|---|---|
| Organic | 757 | 0 | 3805 |  | Free channel |
| Search/SEO | 1186 | 1816 | 2459 | 1.35 | Pays back |
| Affiliates | 1363 | 2586 | 2088 | 0.81 | Does not pay back within a year |
| Display ads | 620 | 3763 | 1749 | 0.46 | Does not pay back within a year |

> **Finding:** Only search/SEO pays back within a year (LTV/CAC = 1.35). Affiliates (0.81) and display (0.46) do not: affiliate rates and the display budget should be reviewed.

### 06. RFM segmentation of depositors as of 30.09.2026

**Question:** whom to retain, whom to win back, whom to treat as VIP?  
**SQL techniques:** NTILE(5) on three metrics, CASE for segments, window functions  
**Query:** [`queries/06_rfm_segments.sql`](queries/06_rfm_segments.sql)

| segment | players | players_pct | avg_recency_days | avg_deposits_cnt | deposits_mln | deposits_share_pct |
|---|---|---|---|---|---|---|
| 1. VIP / Champions | 1008 | 13.0 | 58 | 20.1 | 52.27 | 38.9 |
| 2. Loyal | 958 | 12.4 | 64 | 8.3 | 7.87 | 5.9 |
| 3. New / recent | 1130 | 14.6 | 65 | 2.8 | 3.43 | 2.6 |
| 4. Falling asleep | 1549 | 20.0 | 278 | 10.0 | 28.59 | 21.3 |
| 5. Lost high-value — win back | 1129 | 14.6 | 578 | 13.3 | 37.16 | 27.7 |
| 6. Lost | 1969 | 25.4 | 617 | 4.6 | 5.05 | 3.8 |

> **Finding:** 13% of depositors (VIP) bring 39% of all deposits. A separate valuable segment is "lost high-value" players: 1.1K players and 28% of historical deposits. This is the main target for reactivation campaigns.

### 07. Monthly churn: share of players active last month but not this month

**Question:** is churn growing and in which channel is it higher?  
**SQL techniques:** self-join by month via INTERVAL, conditional shares  
**Query:** [`queries/07_monthly_churn.sql`](queries/07_monthly_churn.sql)

| month | active_prev_month | churn_pct | churn_affiliate_pct | churn_organic_pct |
|---|---|---|---|---|
| 2026-01 | 1190 | 24.9 | 31.1 | 15.9 |
| 2026-02 | 1230 | 28.6 | 35.7 | 20.1 |
| 2026-03 | 1168 | 27.7 | 33.6 | 18.9 |
| 2026-04 | 1206 | 23.0 | 30.4 | 15.6 |
| 2026-05 | 1255 | 25.4 | 29.2 | 22.8 |
| 2026-06 | 1285 | 26.7 | 32.3 | 18.2 |
| 2026-07 | 1269 | 26.2 | 30.4 | 23.3 |
| 2026-08 | 1341 | 25.1 | 31.4 | 18.5 |

_…showing the first 8 of 9 rows._

> **Finding:** Monthly churn stays at 23–29%. For affiliate players it is almost twice as high as for organic ones.

### 08. Revenue concentration: GGR share of the top 1% and top 10% of players (2026)

**Question:** how dependent is the business on VIP players?  
**SQL techniques:** NTILE(100), cumulative shares, totals via GROUPING SETS  
**Query:** [`queries/08_pareto_top_players.sql`](queries/08_pareto_top_players.sql)

| player_group | players | ggr_ths | ggr_share_pct | winners_pct |
|---|---|---|---|---|
| 1. Top 1% | 39 | 2232 | 21.8 | 0.0 |
| 2. Top 2–10% | 351 | 5481 | 53.5 | 0.0 |
| 3. 11–50% | 1524 | 3550 | 34.7 | 0.0 |
| 4. Bottom 50% | 1900 | -1021 | -10.0 | 55.3 |

> **Finding:** The top 10% of players bring 75% of GGR, while the bottom 50% are net negative for the company: more than half of them are winning.

### 09. Players' favorite sport and company margin by sport

**Question:** what do players bet on and where does the company earn more?  
**SQL techniques:** ROW_NUMBER to pick the mode, JOIN of aggregates  
**Query:** [`queries/09_favorite_sport.sql`](queries/09_favorite_sport.sql)

| sport | players_favorite | players_pct | stake_mln | hold_pct | hold_live_pct |
|---|---|---|---|---|---|
| Football | 3926 | 50.7 | 193.4 | 6.33 | 5.36 |
| Tennis | 1079 | 13.9 | 56.7 | 6.06 | 5.04 |
| Basketball | 943 | 12.2 | 47.5 | 5.56 | 4.49 |
| Esports | 939 | 12.1 | 48.1 | 7.14 | 6.24 |
| Hockey | 449 | 5.8 | 25.7 | 5.43 | 4.31 |
| Table tennis | 407 | 5.3 | 24.9 | 5.11 | 6.61 |

> **Finding:** Half of the players are football bettors. Esports has the best margin (7.1%). Live is less profitable than prematch everywhere except table tennis.

### 10. Suspected bonus abuse: many bonuses, little play, withdrawals above deposits

**Question:** whom should the security team review?  
**SQL techniques:** several CTEs with aggregates, HAVING, composite risk score  
**Query:** [`queries/10_bonus_abuse.sql`](queries/10_bonus_abuse.sql)

| risk_score | players | bonuses_ths | avg_bonus_to_deposit_pct | net_outflow_ths |
|---|---|---|---|---|
| 4 | 22 | 274 | 496 | 143 |
| 3 | 75 | 531 | 363 | 360 |
| 2 | 305 | 714 | 124 | 1007 |
| 1 | 2278 | 1314 | 22 | 997 |

> **Finding:** 97 players with a score of 3–4 received 0.8M UAH in bonuses with an average bonus/deposit ratio of 360–500%. The list goes to manual review.

### 11. Intervals between deposits and average deposit size by registration device

**Question:** how often do players top up and does it differ by device?  
**SQL techniques:** LAG per player, date subtraction, PERCENTILE_CONT median  
**Query:** [`queries/11_deposit_intervals.sql`](queries/11_deposit_intervals.sql)

| reg_channel | depositors | deposits_per_player | median_days_between | avg_deposit_uah | repeat_within_7d_pct |
|---|---|---|---|---|---|
| mobile_web | 1943 | 9.4 | 8 | 1816 | 48.6 |
| app | 4770 | 9.2 | 8 | 1819 | 48.2 |
| desktop | 1030 | 9.0 | 8 | 2361 | 49.0 |

> **Finding:** Deposit frequency is the same across devices (median 8 days), but desktop players deposit 30% more per top-up.

### 12. Reactivation: players who returned after a 60+ day break (gaps-and-islands)

**Question:** how many "sleeping" players come back on their own and how much do they bring?  
**SQL techniques:** LAG on activity dates, session marking, gaps-and-islands  
**Query:** [`queries/12_reactivation_gaps.sql`](queries/12_reactivation_gaps.sql)

| pause_length | returns | players | avg_ggr_90d_after_uah | total_ggr_ths |
|---|---|---|---|---|
| 60–119 days | 364 | 364 | 2215 | 806 |
| 120+ days | 486 | 486 | 1554 | 755 |

> **Finding:** 850 returns after a 60+ day break generated 1.6M UAH of GGR in the 90 days after returning. The shorter the break, the more valuable the returning player.

### 13. Live betting share by quarter and live contribution to GGR

**Question:** are players shifting to live and what does it mean for margin?  
**SQL techniques:** DATE_TRUNC('quarter'), shares via FILTER, LAG for change  
**Query:** [`queries/13_live_share_trend.sql`](queries/13_live_share_trend.sql)

| quarter | live_stake_share_pct | live_ggr_share_pct | hold_pct | live_share_change_pp |
|---|---|---|---|---|
| 2024-Q1 | 52.2 | 52.8 | 5.51 |  |
| 2024-Q2 | 55.6 | 65.5 | 5.95 | 3.4 |
| 2024-Q3 | 54.8 | 47.1 | 6.56 | -0.8 |
| 2024-Q4 | 55.0 | 44.3 | 6.78 | 0.3 |
| 2025-Q1 | 55.9 | 44.6 | 5.22 | 0.9 |
| 2025-Q2 | 53.7 | 48.6 | 6.31 | -2.3 |
| 2025-Q3 | 54.7 | 42.6 | 5.08 | 1.1 |
| 2025-Q4 | 55.6 | 49.9 | 7.02 | 0.9 |

_…showing the first 8 of 11 rows._

> **Finding:** The live share is stable (54–56% of turnover), while its contribution to GGR fluctuates more because of lower margin and volatile results.

### 14. "Player profile" data mart for Power BI / CRM

**Question:** how to give marketing a single table with everything important about a player?  
**SQL techniques:** CREATE VIEW, several LEFT JOINs to aggregates, COALESCE, computed status  
**Query:** [`queries/14_view_player_profile.sql`](queries/14_view_player_profile.sql)

| status | players | avg_age | ngr_ths |
|---|---|---|---|
| No deposit | 7257 | 40 | 0 |
| Lost | 5701 | 41 | 12278 |
| Active | 1442 | 41 | 4493 |
| Falling asleep | 600 | 40 | 1603 |

> **Finding:** The player profile view combines registration, FTD, activity, deposits and NGR and assigns a status. It is a ready table for CRM and Power BI.

## Repository structure

```
├── data/        CSV files
├── sql/         schema, load, helper views
├── queries/     15 queries (00 — data quality check)
└── results/     results in CSV
```
