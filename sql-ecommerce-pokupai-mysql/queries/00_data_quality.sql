-- 00. Проверка качества данных
-- Вопрос: нет ли заказов без позиций, доставок до заказа и продаж ниже себестоимости?
-- Приёмы: UNION ALL, NOT EXISTS, SUM(условие) — в MySQL булево выражение суммируется как 0/1
USE pokupai;
SELECT 'Заказов' AS check_name, CAST(COUNT(*) AS CHAR) AS result FROM orders
UNION ALL SELECT 'Период', CONCAT(MIN(order_date), ' — ', MAX(order_date)) FROM orders
UNION ALL SELECT 'Заказы без позиций', CAST(COUNT(*) AS CHAR)
          FROM orders o WHERE NOT EXISTS (SELECT 1 FROM order_items i WHERE i.order_id = o.order_id)
UNION ALL SELECT 'Доставка раньше заказа', CAST(SUM(delivered_date < order_date) AS CHAR) FROM orders
UNION ALL SELECT 'Продажа ниже себестоимости (строк)', CAST(SUM(unit_price < unit_cost) AS CHAR) FROM order_items
UNION ALL SELECT 'Возвраты по неотменённым заказам', CAST(COUNT(*) AS CHAR)
          FROM returns r JOIN orders o USING (order_id) WHERE o.status <> 'cancelled';
