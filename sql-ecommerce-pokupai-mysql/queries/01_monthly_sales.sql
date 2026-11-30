-- 01. Продажи по месяцам 2026 года: заказы, выручка, средний чек, доля отмен и возвратов
-- Вопрос: как растёт магазин и сколько теряем на отменах?
-- Приёмы: DATE_FORMAT, агрегаты с условием (CASE), LAG
USE pokupai;
WITH m AS (
    SELECT DATE_FORMAT(o.order_date, '%Y-%m')                                     AS ym,
           COUNT(DISTINCT o.order_id)                                             AS orders,
           SUM(CASE WHEN o.status <> 'cancelled' THEN l.revenue END)              AS revenue,
           SUM(CASE WHEN o.status <> 'cancelled' THEN l.gross_profit END)         AS gross_profit,
           COUNT(DISTINCT CASE WHEN o.status = 'cancelled' THEN o.order_id END)   AS cancelled,
           COUNT(DISTINCT CASE WHEN o.status = 'returned'  THEN o.order_id END)   AS returned
    FROM orders o
    JOIN v_order_lines l ON l.order_id = o.order_id
    WHERE o.order_date >= '2026-01-01'
    GROUP BY ym
)
SELECT ym,
       orders,
       ROUND(revenue / 1e6, 2)                                        AS revenue_mln,
       ROUND(revenue / (orders - cancelled))                          AS avg_order_value,
       ROUND(100 * gross_profit / revenue, 1)                         AS margin_pct,
       ROUND(100 * cancelled / orders, 1)                             AS cancel_pct,
       ROUND(100 * returned / orders, 1)                              AS return_pct,
       ROUND(100 * (revenue / LAG(revenue) OVER (ORDER BY ym) - 1), 1) AS revenue_mom_pct
FROM m
ORDER BY ym;
