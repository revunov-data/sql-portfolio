-- =====================================================================
-- БудМаркет: схема аналитической базы (PostgreSQL 14+)
-- Модель «звезда»: справочники stores, categories + таблицы фактов
-- =====================================================================
DROP SCHEMA IF EXISTS retail CASCADE;
CREATE SCHEMA retail;
SET search_path TO retail;

CREATE TABLE stores (
    store_id       SMALLINT      PRIMARY KEY,
    store_name     VARCHAR(50)   NOT NULL UNIQUE,
    city           VARCHAR(50)   NOT NULL,
    format         VARCHAR(30)   NOT NULL CHECK (format IN ('Гипермаркет XL', 'Гипермаркет', 'Магазин у дома')),
    sales_area_m2  INTEGER       NOT NULL CHECK (sales_area_m2 > 0),
    opened_on      DATE          NOT NULL,
    region         VARCHAR(30)   NOT NULL
);

CREATE TABLE categories (
    category_id    SMALLINT      PRIMARY KEY,
    category_name  VARCHAR(50)   NOT NULL UNIQUE
);

-- Продажи: одна строка = магазин × категория × день
CREATE TABLE sales_daily (
    sale_date      DATE          NOT NULL,
    store_id       SMALLINT      NOT NULL REFERENCES stores,
    category_id    SMALLINT      NOT NULL REFERENCES categories,
    revenue        NUMERIC(14,2) NOT NULL CHECK (revenue >= 0),
    cogs           NUMERIC(14,2) NOT NULL CHECK (cogs >= 0),
    units          INTEGER       NOT NULL,
    online_revenue NUMERIC(14,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (sale_date, store_id, category_id)
);
CREATE INDEX ix_sales_store_date ON sales_daily (store_id, sale_date);

-- Трафик: магазин × день
CREATE TABLE traffic_daily (
    visit_date     DATE          NOT NULL,
    store_id       SMALLINT      NOT NULL REFERENCES stores,
    receipts       INTEGER       NOT NULL,
    visitors       INTEGER       NOT NULL,
    PRIMARY KEY (visit_date, store_id)
);

-- План выручки: магазин × месяц (первое число месяца)
CREATE TABLE sales_plan (
    month          DATE          NOT NULL CHECK (EXTRACT(DAY FROM month) = 1),
    store_id       SMALLINT      NOT NULL REFERENCES stores,
    plan_revenue   NUMERIC(14,2) NOT NULL,
    PRIMARY KEY (month, store_id)
);

-- Товарный запас по себестоимости на конец месяца
CREATE TABLE stock_month_end (
    month          DATE          NOT NULL,
    store_id       SMALLINT      NOT NULL REFERENCES stores,
    category_id    SMALLINT      NOT NULL REFERENCES categories,
    stock_value    NUMERIC(14,2) NOT NULL,
    PRIMARY KEY (month, store_id, category_id)
);
