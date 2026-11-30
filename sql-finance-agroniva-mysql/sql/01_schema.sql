-- =====================================================================
-- АгроНива: финансовая отчётность агрохолдинга из проводок (MySQL 8.0+)
-- Цикл: затраты в поле → незавершённое производство → урожай на складе → себестоимость продаж
-- =====================================================================
CREATE DATABASE IF NOT EXISTS agroniva_fin CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE agroniva_fin;

DROP VIEW IF EXISTS v_bi_crop_month, v_balance_month, v_pnl_month, v_account_month, v_months;
DROP TABLE IF EXISTS journal_lines, journal_entries, chart_of_accounts, sales_contracts, harvest_results;

CREATE TABLE chart_of_accounts (
    account_code  CHAR(4)      PRIMARY KEY,
    account_name  VARCHAR(80)  NOT NULL,
    account_type  VARCHAR(15)  NOT NULL,       -- Актив, Обязательство, Капитал, Доход, Расход
    normal_side   CHAR(1)      NOT NULL,       -- D / C
    statement     CHAR(2)      NOT NULL,       -- BS / PL
    report_line   VARCHAR(60)  NOT NULL,
    line_order    SMALLINT     NOT NULL
) ENGINE = InnoDB;

CREATE TABLE journal_entries (
    entry_id       INT           PRIMARY KEY,
    entry_date     DATE          NOT NULL,
    description    VARCHAR(150)  NOT NULL,
    document_type  VARCHAR(40)   NOT NULL,
    INDEX ix_entries_date (entry_date)
) ENGINE = InnoDB;

CREATE TABLE journal_lines (
    line_id       INT            PRIMARY KEY,
    entry_id      INT            NOT NULL,
    account_code  CHAR(4)        NOT NULL,
    debit         DECIMAL(16,2)  NOT NULL DEFAULT 0,
    credit        DECIMAL(16,2)  NOT NULL DEFAULT 0,
    crop          VARCHAR(30)    NULL,         -- аналитика по культуре (для сегментного P&L)
    INDEX ix_lines_account (account_code),
    CONSTRAINT fk_lines_entry   FOREIGN KEY (entry_id)     REFERENCES journal_entries (entry_id),
    CONSTRAINT fk_lines_account FOREIGN KEY (account_code) REFERENCES chart_of_accounts (account_code),
    CONSTRAINT chk_one_side CHECK (debit = 0 OR credit = 0)
) ENGINE = InnoDB;

-- Операционные данные: контракты продаж (объём, цена в USD, курс) и результаты урожая
CREATE TABLE sales_contracts (
    month        DATE           NOT NULL,
    crop         VARCHAR(30)    NOT NULL,
    channel      VARCHAR(40)    NOT NULL,
    volume_t     DECIMAL(12,1)  NOT NULL,
    price_usd    DECIMAL(8,1)   NOT NULL,
    fx_rate      DECIMAL(6,2)   NOT NULL,
    revenue_uah  DECIMAL(16,2)  NOT NULL,
    PRIMARY KEY (month, crop, channel)
) ENGINE = InnoDB;

CREATE TABLE harvest_results (
    harvest_year     SMALLINT       NOT NULL,
    crop             VARCHAR(30)    NOT NULL,
    area_ha          INT            NOT NULL,
    gross_t          DECIMAL(12,1)  NOT NULL,     -- 0 — культура ещё не убрана
    field_costs_uah  DECIMAL(16,0)  NOT NULL,
    PRIMARY KEY (harvest_year, crop)
) ENGINE = InnoDB;
