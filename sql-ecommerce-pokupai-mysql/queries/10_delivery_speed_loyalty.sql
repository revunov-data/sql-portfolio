-- 10. Скорость доставки и лояльность: возвращаются ли покупатели после медленной доставки?
-- Вопрос: стоит ли инвестировать в ускорение доставки в регионах?
-- Приёмы: первая покупка через ROW_NUMBER, DATEDIFF, EXISTS, группировка по региону и скорости
USE pokupai;
WITH first_order AS (
    SELECT o.*, ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_date, o.order_id) AS n
    FROM orders o WHERE o.status <> 'cancelled'
)
SELECT c.region,
       CASE WHEN DATEDIFF(f.delivered_date, f.order_date) <= 2 THEN '1–2 дня'
            WHEN DATEDIFF(f.delivered_date, f.order_date) <= 3 THEN '3 дня'
            ELSE '4+ дня' END                                           AS first_delivery,
       COUNT(*)                                                         AS buyers,
       ROUND(100 * AVG(EXISTS (SELECT 1 FROM orders o2
                               WHERE o2.customer_id = f.customer_id AND o2.order_date > f.order_date
                                 AND o2.status <> 'cancelled')), 1)     AS repeat_pct
FROM first_order f
JOIN customers c ON c.customer_id = f.customer_id
WHERE f.n = 1 AND f.order_date < '2026-04-01'
GROUP BY c.region, first_delivery
HAVING COUNT(*) >= 100
ORDER BY c.region, first_delivery;
