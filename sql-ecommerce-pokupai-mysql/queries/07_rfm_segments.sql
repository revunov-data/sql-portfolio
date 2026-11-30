-- 07. RFM-сегментация покупателей на 30.09.2026
-- Вопрос: кому отправлять какую рассылку?
-- Приёмы: NTILE(5), CASE-сегменты, доли в окне
USE pokupai;
WITH base AS (
    SELECT o.customer_id,
           DATEDIFF('2026-09-30', MAX(o.order_date))  AS recency_days,
           COUNT(DISTINCT o.order_id)                 AS frequency,
           SUM(l.revenue)                             AS monetary
    FROM orders o JOIN v_order_lines l ON l.order_id = o.order_id
    WHERE o.status = 'delivered'
    GROUP BY o.customer_id
), s AS (
    SELECT *, NTILE(5) OVER (ORDER BY recency_days DESC) AS r,
              NTILE(5) OVER (ORDER BY frequency)         AS f,
              NTILE(5) OVER (ORDER BY monetary)          AS m
    FROM base
), seg AS (
    SELECT *, CASE WHEN r >= 4 AND f >= 4             THEN '1. Чемпионы'
                   WHEN r >= 3 AND f >= 3             THEN '2. Лояльные'
                   WHEN r >= 4 AND f <= 2             THEN '3. Новички'
                   WHEN r <= 2 AND f >= 3 AND m >= 3  THEN '4. Под угрозой ухода'
                   WHEN r <= 2                        THEN '5. Потерянные'
                   ELSE '6. Нужен стимул' END AS segment
    FROM s
)
SELECT segment, COUNT(*) AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)          AS customers_pct,
       ROUND(AVG(recency_days))                                  AS avg_recency_days,
       ROUND(AVG(frequency), 1)                                  AS avg_orders,
       ROUND(100 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS revenue_share_pct
FROM seg
GROUP BY segment
ORDER BY segment;
