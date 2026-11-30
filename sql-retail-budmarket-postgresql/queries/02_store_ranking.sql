-- 02. Рейтинг магазинов 2026 года и их доля в выручке сети
-- Вопрос: какие магазины делают выручку и какой у них вклад?
-- Приёмы: оконные функции RANK и SUM() OVER (), накопительная доля
SET search_path TO retail;
WITH r AS (
    SELECT st.store_name, st.format, SUM(s.revenue) AS revenue
    FROM sales_daily s
    JOIN stores st USING (store_id)
    WHERE s.sale_date >= DATE '2026-01-01'
    GROUP BY st.store_name, st.format
)
SELECT RANK() OVER (ORDER BY revenue DESC)                                         AS rnk,
       store_name, format,
       ROUND(revenue / 1e6, 1)                                                      AS revenue_mln_uah,
       ROUND(100 * revenue / SUM(revenue) OVER (), 1)                               AS share_pct,
       ROUND(100 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 1) AS cumulative_share_pct
FROM r
ORDER BY rnk;
