-- =====================================================================
-- ТехноДистрибуция: учётная база для финансовой отчётности (PostgreSQL 14+)
-- План счетов → журнал проводок (двойная запись) → P&L, баланс, Cash Flow
-- =====================================================================
DROP SCHEMA IF EXISTS fin CASCADE;
CREATE SCHEMA fin;
SET search_path TO fin;

CREATE TABLE chart_of_accounts (
    account_code        VARCHAR(4)   PRIMARY KEY,
    account_name        VARCHAR(80)  NOT NULL,
    account_type        VARCHAR(15)  NOT NULL CHECK (account_type IN ('Актив', 'Обязательство', 'Капитал', 'Доход', 'Расход')),
    normal_side         CHAR(1)      NOT NULL CHECK (normal_side IN ('D', 'C')),
    statement           VARCHAR(2)   NOT NULL CHECK (statement IN ('BS', 'PL')),   -- баланс или отчёт о прибылях
    report_line         VARCHAR(60)  NOT NULL,                                     -- строка отчёта
    line_order          SMALLINT     NOT NULL,
    cash_flow_activity  VARCHAR(20)  NOT NULL                                      -- раздел ДДС для косвенного метода
);

CREATE TABLE journal_entries (
    entry_id       INTEGER      PRIMARY KEY,
    entry_date     DATE         NOT NULL,
    description    VARCHAR(120) NOT NULL,
    document_type  VARCHAR(40)  NOT NULL
);
CREATE INDEX ix_entries_date ON journal_entries (entry_date);

CREATE TABLE journal_lines (
    line_id       INTEGER       PRIMARY KEY,
    entry_id      INTEGER       NOT NULL REFERENCES journal_entries,
    account_code  VARCHAR(4)    NOT NULL REFERENCES chart_of_accounts,
    debit         NUMERIC(16,2) NOT NULL DEFAULT 0 CHECK (debit  >= 0),
    credit        NUMERIC(16,2) NOT NULL DEFAULT 0 CHECK (credit >= 0),
    CHECK (debit = 0 OR credit = 0)                         -- строка — либо дебет, либо кредит
);
CREATE INDEX ix_lines_entry   ON journal_lines (entry_id);
CREATE INDEX ix_lines_account ON journal_lines (account_code);

CREATE TABLE budget_pnl (
    month         DATE          NOT NULL,
    account_code  VARCHAR(4)    NOT NULL REFERENCES chart_of_accounts,
    amount        NUMERIC(16,2) NOT NULL,                  -- в «естественном» знаке: доходы и расходы положительные
    PRIMARY KEY (month, account_code)
);
