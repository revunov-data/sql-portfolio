-- 09. Скидки: как размер скидки влияет на чек, маржу и количество позиций
-- Вопрос: окупаются ли промо-акции?
-- Приёмы: группировка по CASE-корзинам, агрегаты на уровне заказа через подзапрос
USE pokupai;
SELECT CASE WHEN discount_pct = 0   THEN '0% (без скидки)'
            WHEN discount_pct <= 10 THEN '2. 5–10%'
            ELSE '3. 15–20%' END                       AS discount_band,
       COUNT(*)                                        AS orders,
       ROUND(AVG(order_revenue))                       AS avg_order_value,
       ROUND(AVG(items), 2)                            AS avg_items,
       ROUND(100 * SUM(order_gp) / SUM(order_revenue), 1) AS margin_pct,
       ROUND(AVG(order_gp))                            AS avg_gross_profit_per_order
FROM (
    SELECT o.order_id, o.discount_pct,
           SUM(l.revenue) AS order_revenue, SUM(l.gross_profit) AS order_gp, SUM(l.quantity) AS items
    FROM orders o JOIN v_order_lines l ON l.order_id = o.order_id
    WHERE o.status = 'delivered'
    GROUP BY o.order_id, o.discount_pct
) t
GROUP BY discount_band
ORDER BY discount_band;
