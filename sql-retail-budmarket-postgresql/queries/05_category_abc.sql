-- 05. ABC-анализ категорий по валовой прибыли 2026 года
-- Вопрос: какие категории дают 80% прибыли, а какие — «хвост»?
-- Приёмы: накопительная сумма в окне, CASE для классов A/B/C
SET search_path TO retail;
WITH c AS (
    SELECT cat.category_name,
           SUM(s.revenue)          AS revenue,
           SUM(s.revenue - s.cogs) AS gross_profit
    FROM sales_daily s JOIN categories cat USING (category_id)
    WHERE s.sale_date >= DATE '2026-01-01'
    GROUP BY cat.category_name
), cum AS (
    SELECT *,
           SUM(gross_profit) OVER (ORDER BY gross_profit DESC) / SUM(gross_profit) OVER () AS cum_share
    FROM c
)
SELECT category_name,
       ROUND(revenue / 1e6)                       AS revenue_mln,
       ROUND(gross_profit / 1e6)                  AS gross_profit_mln,
       ROUND(100 * gross_profit / revenue, 1)     AS margin_pct,
       ROUND(100 * cum_share, 1)                  AS cum_profit_share_pct,
       CASE WHEN cum_share <= 0.8 THEN 'A' WHEN cum_share <= 0.95 THEN 'B' ELSE 'C' END AS abc_class
FROM cum
ORDER BY gross_profit DESC;
