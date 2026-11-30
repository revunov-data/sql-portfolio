-- =====================================================================
-- Интернет-магазин «Покупай»: аналитическая база (MySQL 8.0+)
-- =====================================================================
CREATE DATABASE IF NOT EXISTS pokupai CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE pokupai;

DROP VIEW  IF EXISTS v_order_lines;
DROP TABLE IF EXISTS returns, order_items, orders, funnel_daily, products, customers;

CREATE TABLE customers (
    customer_id         INT          PRIMARY KEY,
    signup_date         DATE         NOT NULL,
    region              VARCHAR(20)  NOT NULL,
    gender              CHAR(1)      NOT NULL,
    birth_year          SMALLINT     NOT NULL,
    acquisition_channel VARCHAR(40)  NOT NULL
) ENGINE = InnoDB;

CREATE TABLE products (
    product_id    INT            PRIMARY KEY,
    product_name  VARCHAR(100)   NOT NULL,
    category      VARCHAR(40)    NOT NULL,
    brand         VARCHAR(30)    NOT NULL,
    list_price    DECIMAL(10,2)  NOT NULL,
    unit_cost     DECIMAL(10,2)  NOT NULL,
    INDEX ix_products_category (category)
) ENGINE = InnoDB;

CREATE TABLE orders (
    order_id        INT           PRIMARY KEY,
    customer_id     INT           NOT NULL,
    order_date      DATE          NOT NULL,
    status          ENUM('delivered', 'cancelled', 'returned') NOT NULL,
    device          ENUM('mobile', 'desktop', 'app')           NOT NULL,
    promo           VARCHAR(3)    NOT NULL,
    discount_pct    TINYINT       NOT NULL DEFAULT 0,
    delivered_date  DATE          NULL,
    payment_method  VARCHAR(30)   NOT NULL,
    INDEX ix_orders_customer (customer_id, order_date),
    INDEX ix_orders_date (order_date),
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
) ENGINE = InnoDB;

CREATE TABLE order_items (
    item_id     INT            PRIMARY KEY,
    order_id    INT            NOT NULL,
    product_id  INT            NOT NULL,
    quantity    INT            NOT NULL,
    unit_price  DECIMAL(10,2)  NOT NULL,      -- цена продажи с учётом скидки
    unit_cost   DECIMAL(10,2)  NOT NULL,
    CONSTRAINT fk_items_order   FOREIGN KEY (order_id)   REFERENCES orders (order_id),
    CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products (product_id)
) ENGINE = InnoDB;

CREATE TABLE returns (
    return_id      INT            PRIMARY KEY,
    order_id       INT            NOT NULL,
    product_id     INT            NOT NULL,
    return_date    DATE           NOT NULL,
    reason         VARCHAR(60)    NOT NULL,
    refund_amount  DECIMAL(10,2)  NOT NULL,
    CONSTRAINT fk_returns_order FOREIGN KEY (order_id) REFERENCES orders (order_id)
) ENGINE = InnoDB;

-- Воронка сайта по дням (выгрузка из веб-аналитики)
CREATE TABLE funnel_daily (
    event_date      DATE         NOT NULL,
    device          VARCHAR(10)  NOT NULL,
    traffic_source  VARCHAR(40)  NOT NULL,
    sessions        INT          NOT NULL,
    product_views   INT          NOT NULL,
    add_to_cart     INT          NOT NULL,
    checkouts       INT          NOT NULL,
    orders          INT          NOT NULL,
    PRIMARY KEY (event_date, device, traffic_source)
) ENGINE = InnoDB;
