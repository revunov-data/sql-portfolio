-- Загрузка CSV. Нужен local_infile: на сервере  SET GLOBAL local_infile = 1;
-- клиент:  mysql --local-infile=1 -u root -p pokupai < sql/02_load.sql   (запускать из корня репозитория)
USE pokupai;
SET FOREIGN_KEY_CHECKS = 0;

LOAD DATA LOCAL INFILE 'data/customers.csv' INTO TABLE customers
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/products.csv' INTO TABLE products
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/orders.csv' INTO TABLE orders
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (order_id, customer_id, order_date, status, device, promo, discount_pct, @delivered, payment_method)
  SET delivered_date = NULLIF(@delivered, '');            -- пустая дата у отменённых заказов → NULL
LOAD DATA LOCAL INFILE 'data/order_items.csv' INTO TABLE order_items
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/returns.csv' INTO TABLE returns
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/funnel_daily.csv' INTO TABLE funnel_daily
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

SET FOREIGN_KEY_CHECKS = 1;

-- Представление «строка заказа + товар + заказ», на нём построены многие запросы
CREATE OR REPLACE VIEW v_order_lines AS
SELECT oi.order_id, o.customer_id, o.order_date, o.status, o.device, o.promo, o.discount_pct,
       p.product_id, p.product_name, p.category, p.brand,
       oi.quantity,
       oi.quantity * oi.unit_price                      AS revenue,
       oi.quantity * (oi.unit_price - oi.unit_cost)     AS gross_profit
FROM order_items oi
JOIN orders   o ON o.order_id   = oi.order_id
JOIN products p ON p.product_id = oi.product_id;

SELECT 'orders' AS tbl, COUNT(*) AS rows_loaded FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'funnel_daily', COUNT(*) FROM funnel_daily;
