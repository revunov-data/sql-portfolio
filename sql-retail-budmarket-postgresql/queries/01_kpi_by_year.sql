-- 01. Ключевые показатели сети по годам (январь–сентябрь, сопоставимый период)
-- Вопрос: как изменились выручка, маржа, чеки и средний чек?
-- Приёмы: CTE, JOIN двух агрегатов, ROUND, NULLIF
SET search_path TO retail;
WITH s AS (
    SELECT EXTRACT(YEAR FROM sale_date)::int AS yr,
           SUM(revenue) AS revenue, SUM(revenue - cogs) AS gross_profit, SUM(online_revenue) AS online
    FROM sales_daily
    WHERE EXTRACT(MONTH FROM sale_date) <= 9
    GROUP BY 1
), t AS (
    SELECT EXTRACT(YEAR FROM visit_date)::int AS yr, SUM(receipts) AS receipts, SUM(visitors) AS visitors
    FROM traffic_daily
    WHERE EXTRACT(MONTH FROM visit_date) <= 9
    GROUP BY 1
)
SELECT s.yr                                                  AS year,
       ROUND(s.revenue / 1e9, 2)                             AS revenue_bn_uah,
       ROUND(100 * s.gross_profit / s.revenue, 1)            AS gross_margin_pct,
       t.receipts,
       ROUND(s.revenue / NULLIF(t.receipts, 0))              AS avg_check_uah,
       ROUND(100.0 * t.receipts / NULLIF(t.visitors, 0), 1)  AS conversion_pct,
       ROUND(100 * s.online / s.revenue, 1)                  AS online_share_pct
FROM s JOIN t USING (yr)
ORDER BY year;
