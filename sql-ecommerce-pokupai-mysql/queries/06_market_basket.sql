-- 06. Анализ корзины: какие категории покупают вместе (support, confidence, lift)
-- Вопрос: что предлагать в блоке «С этим товаром покупают»?
-- Приёмы: самосоединение позиций заказа, метрики ассоциативных правил, LIMIT
USE pokupai;
WITH oc AS (                                   -- уникальные категории в каждом заказе
    SELECT DISTINCT l.order_id, l.category FROM v_order_lines l WHERE l.status <> 'cancelled'
), total AS (
    SELECT COUNT(DISTINCT order_id) AS n FROM oc
), cat_cnt AS (
    SELECT category, COUNT(*) AS n_cat FROM oc GROUP BY category
), pairs AS (
    SELECT a.category AS cat_a, b.category AS cat_b, COUNT(*) AS n_pair
    FROM oc a JOIN oc b ON a.order_id = b.order_id AND a.category < b.category
    GROUP BY a.category, b.category
)
SELECT p.cat_a, p.cat_b, p.n_pair AS orders_together,
       ROUND(100 * p.n_pair / t.n, 2)                                  AS support_pct,
       ROUND(100 * p.n_pair / ca.n_cat, 1)                             AS confidence_a_to_b_pct,
       ROUND((p.n_pair / t.n) / ((ca.n_cat / t.n) * (cb.n_cat / t.n)), 2) AS lift
FROM pairs p
CROSS JOIN total t
JOIN cat_cnt ca ON ca.category = p.cat_a
JOIN cat_cnt cb ON cb.category = p.cat_b
ORDER BY lift DESC
LIMIT 10;
-- lift > 1: категории покупают вместе чаще, чем случайно
