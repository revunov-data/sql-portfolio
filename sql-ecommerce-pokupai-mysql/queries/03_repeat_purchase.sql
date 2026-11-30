-- 03. Повторные покупки: доля вернувшихся и время до второго заказа по каналам привлечения
-- Вопрос: какой канал приводит лояльных покупателей?
-- Приёмы: ROW_NUMBER по покупателю, LEAD для даты следующего заказа, DATEDIFF
USE pokupai;
WITH ord AS (
    SELECT o.customer_id, o.order_date,
           ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_date, o.order_id) AS n,
           LEAD(o.order_date) OVER (PARTITION BY o.customer_id ORDER BY o.order_date, o.order_id) AS next_date
    FROM orders o
    WHERE o.status <> 'cancelled'
), firsts AS (
    SELECT customer_id, order_date AS first_date, next_date FROM ord WHERE n = 1
)
SELECT c.acquisition_channel,
       COUNT(*)                                                                AS buyers,
       ROUND(100 * AVG(f.next_date IS NOT NULL), 1)                            AS repeat_pct,
       ROUND(100 * SUM(DATEDIFF(f.next_date, f.first_date) <= 90) / COUNT(*), 1) AS repeat_90d_pct,
       ROUND(AVG(DATEDIFF(f.next_date, f.first_date)))                         AS avg_days_to_2nd
FROM firsts f
JOIN customers c ON c.customer_id = f.customer_id
WHERE f.first_date < '2026-04-01'                     -- у покупателя было минимум полгода на повтор
GROUP BY c.acquisition_channel
ORDER BY repeat_pct DESC;
-- SUM(условие) не учитывает NULL (у покупателей без второго заказа), а делим на всех покупателей —
-- поэтому repeat_90d_pct — доля всех покупателей, вернувшихся в течение 90 дней
