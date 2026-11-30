-- 08. Возвраты: доля возвратов по категориям, главная причина и потерянная выручка
-- Вопрос: где возвраты бьют по деньгам сильнее всего и почему?
-- Приёмы: два уровня агрегации, ROW_NUMBER для главной причины, LEFT JOIN
USE pokupai;
WITH cat_orders AS (
    SELECT category, COUNT(DISTINCT order_id) AS orders
    FROM v_order_lines WHERE status <> 'cancelled'
    GROUP BY category
), r AS (
    SELECT p.category, r.reason, COUNT(*) AS cnt, SUM(r.refund_amount) AS refund
    FROM returns r JOIN products p ON p.product_id = r.product_id
    GROUP BY p.category, r.reason
), top_reason AS (
    SELECT category, reason, ROW_NUMBER() OVER (PARTITION BY category ORDER BY cnt DESC) AS rn FROM r
)
SELECT co.category,
       SUM(r.cnt)                                    AS returns_cnt,
       ROUND(100 * SUM(r.cnt) / co.orders, 1)        AS return_rate_pct,
       ROUND(SUM(r.refund) / 1e3)                    AS refunds_ths,
       MAX(CASE WHEN tr.rn = 1 THEN tr.reason END)   AS main_reason
FROM cat_orders co
LEFT JOIN r           ON r.category = co.category
LEFT JOIN top_reason tr ON tr.category = co.category AND tr.reason = r.reason
GROUP BY co.category, co.orders
ORDER BY return_rate_pct DESC;
