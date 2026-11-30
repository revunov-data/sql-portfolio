-- 02. Сегментный P&L: выручка, себестоимость и валовая маржа по культурам за сезон
-- Вопрос: какие культуры зарабатывают, а какие продаются почти по себестоимости?
-- Приёмы: аналитическое измерение в проводках (crop), условная агрегация по счетам и сезонам, доля в итоге
USE agroniva_fin;
WITH x AS (
    SELECT l.crop, m.season,
           SUM(CASE WHEN l.account_code = '4000' THEN l.credit - l.debit END) AS revenue,
           SUM(CASE WHEN l.account_code = '5000' THEN l.debit - l.credit END) AS cogs
    FROM journal_lines l
    JOIN journal_entries e ON e.entry_id = l.entry_id
    JOIN v_months m ON m.month = DATE_FORMAT(e.entry_date, '%Y-%m-01') + INTERVAL 0 DAY
    WHERE l.account_code IN ('4000', '5000') AND m.season IN ('2024/25', '2025/26')
    GROUP BY l.crop, m.season
)
SELECT crop, season,
       ROUND(revenue / 1e6, 1)                                                AS revenue_mln,
       ROUND((revenue - cogs) / 1e6, 1)                                       AS gross_profit_mln,
       ROUND(100 * (revenue - cogs) / revenue, 1)                             AS gross_margin_pct,
       ROUND(100 * (revenue - cogs) / SUM(revenue - cogs) OVER (PARTITION BY season), 1) AS share_of_gp_pct
FROM x
ORDER BY season, gross_profit_mln DESC;
