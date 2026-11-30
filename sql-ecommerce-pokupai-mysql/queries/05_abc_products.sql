-- 05. ABC-анализ товаров по валовой прибыли 2026 года
-- Вопрос: сколько товаров дают 80% прибыли и какие из них «хвост»?
-- Приёмы: накопительная сумма в окне, CASE, итог по классам
USE pokupai;
WITH p AS (
    SELECT product_id, product_name, category, SUM(gross_profit) AS gp
    FROM v_order_lines
    WHERE status = 'delivered' AND order_date >= '2026-01-01'
    GROUP BY product_id, product_name, category
), c AS (
    SELECT *, SUM(gp) OVER (ORDER BY gp DESC ROWS UNBOUNDED PRECEDING) / SUM(gp) OVER () AS cum_share
    FROM p
), cls AS (
    SELECT *, CASE WHEN cum_share <= 0.8 THEN 'A' WHEN cum_share <= 0.95 THEN 'B' ELSE 'C' END AS abc FROM c
)
SELECT abc,
       COUNT(*)                                          AS products,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)  AS products_pct,
       ROUND(SUM(gp) / 1e6, 2)                           AS gross_profit_mln,
       ROUND(100 * SUM(gp) / SUM(SUM(gp)) OVER (), 1)    AS profit_share_pct,
       GROUP_CONCAT(DISTINCT category ORDER BY category SEPARATOR ', ') AS categories
FROM cls
GROUP BY abc
ORDER BY abc;
