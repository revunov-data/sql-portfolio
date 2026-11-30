-- 14. Хранимая процедура «карточка покупателя» для службы поддержки
-- Вопрос: как оператору быстро увидеть историю клиента по его ID?
-- Приёмы: CREATE PROCEDURE, параметр IN, DELIMITER, несколько результирующих наборов, SIGNAL
USE pokupai;
DROP PROCEDURE IF EXISTS sp_customer_card;
DELIMITER //
CREATE PROCEDURE sp_customer_card(IN p_customer_id INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Покупатель не найден';
    END IF;

    -- 1) профиль и итоги
    SELECT c.customer_id, c.region, c.acquisition_channel, c.signup_date,
           COUNT(DISTINCT o.order_id)                                  AS orders,
           SUM(o.status = 'returned')                                  AS returned_orders,
           ROUND(SUM(CASE WHEN o.status = 'delivered' THEN l.revenue END)) AS revenue,
           MAX(o.order_date)                                           AS last_order
    FROM customers c
    LEFT JOIN orders o        ON o.customer_id = c.customer_id
    LEFT JOIN v_order_lines l ON l.order_id = o.order_id
    WHERE c.customer_id = p_customer_id
    GROUP BY c.customer_id, c.region, c.acquisition_channel, c.signup_date;

    -- 2) последние 5 заказов
    SELECT o.order_id, o.order_date, o.status, o.delivered_date,
           GROUP_CONCAT(p.product_name SEPARATOR '; ') AS products
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    JOIN products p     ON p.product_id = oi.product_id
    WHERE o.customer_id = p_customer_id
    GROUP BY o.order_id, o.order_date, o.status, o.delivered_date
    ORDER BY o.order_date DESC
    LIMIT 5;
END //
DELIMITER ;

-- Пример вызова
CALL sp_customer_card(42);
