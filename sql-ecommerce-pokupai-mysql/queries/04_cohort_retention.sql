-- 04. Квартальные когорты: сколько покупателей вернулось за 90, 180 и 365 дней
-- Вопрос: улучшается ли удержание новых покупателей со временем?
-- Приёмы: когорта через CONCAT(YEAR, QUARTER), коррелированный EXISTS, условные доли
USE pokupai;
WITH firsts AS (
    SELECT customer_id, MIN(order_date) AS first_date
    FROM orders WHERE status <> 'cancelled'
    GROUP BY customer_id
)
SELECT CONCAT(YEAR(f.first_date), '-Q', QUARTER(f.first_date))              AS cohort,
       COUNT(*)                                                             AS new_buyers,
       ROUND(100 * AVG(EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = f.customer_id AND o.status <> 'cancelled'
                               AND o.order_date >  f.first_date
                               AND o.order_date <= f.first_date + INTERVAL 90 DAY)), 1)  AS ret_90d_pct,
       ROUND(100 * AVG(EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = f.customer_id AND o.status <> 'cancelled'
                               AND o.order_date >  f.first_date
                               AND o.order_date <= f.first_date + INTERVAL 180 DAY)), 1) AS ret_180d_pct,
       ROUND(100 * AVG(EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = f.customer_id AND o.status <> 'cancelled'
                               AND o.order_date >  f.first_date
                               AND o.order_date <= f.first_date + INTERVAL 365 DAY)), 1) AS ret_365d_pct
FROM firsts f
WHERE f.first_date < '2025-10-01'                  -- когорты, у которых прошёл полный год
GROUP BY cohort
ORDER BY cohort;
