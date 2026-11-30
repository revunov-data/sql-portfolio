-- 13. Категория первой покупки и ценность покупателя за 12 месяцев
-- Вопрос: с какой категории лучше «заходить» новым покупателям — где выгоднее реклама?
-- Приёмы: несколько CTE, главная категория заказа через ROW_NUMBER, интервалы дат
USE pokupai;
WITH first_order AS (
    SELECT customer_id, order_id, order_date
    FROM (SELECT o.customer_id, o.order_id, o.order_date,
                 ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_date, o.order_id) AS n
          FROM orders o WHERE o.status = 'delivered') t
    WHERE n = 1 AND order_date < '2025-10-01'
), entry_cat AS (
    SELECT order_id, category
    FROM (SELECT order_id, category, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY revenue DESC) AS rn
          FROM v_order_lines) t
    WHERE rn = 1
), value_12m AS (
    SELECT f.customer_id, SUM(l.gross_profit) AS gp_12m, COUNT(DISTINCT l.order_id) AS orders_12m
    FROM first_order f
    JOIN v_order_lines l ON l.customer_id = f.customer_id AND l.status = 'delivered'
                        AND l.order_date < f.order_date + INTERVAL 12 MONTH
    GROUP BY f.customer_id
)
SELECT e.category                         AS entry_category,
       COUNT(*)                           AS customers,
       ROUND(AVG(v.orders_12m), 2)        AS orders_12m,
       ROUND(AVG(v.gp_12m))               AS gross_profit_12m_uah
FROM first_order f
JOIN entry_cat e ON e.order_id = f.order_id
JOIN value_12m v ON v.customer_id = f.customer_id
GROUP BY e.category
ORDER BY gross_profit_12m_uah DESC;
