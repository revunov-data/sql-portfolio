-- =====================================================================
-- BetNova: игровая аналитика по игрокам (PostgreSQL 14+)
-- =====================================================================
DROP SCHEMA IF EXISTS betting CASCADE;
CREATE SCHEMA betting;
SET search_path TO betting;

CREATE TABLE players (
    player_id          INTEGER     PRIMARY KEY,
    registered_on      DATE        NOT NULL,
    acquisition_source VARCHAR(30) NOT NULL,
    reg_channel        VARCHAR(20) NOT NULL CHECK (reg_channel IN ('app', 'mobile_web', 'desktop')),
    region             VARCHAR(20) NOT NULL,
    birth_year         SMALLINT    NOT NULL,
    gender             CHAR(1)     NOT NULL CHECK (gender IN ('M', 'F'))
);

-- Ставки, агрегированные до игрока × дня × вида спорта × типа ставки
CREATE TABLE bets_daily (
    player_id   INTEGER       NOT NULL REFERENCES players,
    bet_date    DATE          NOT NULL,
    sport       VARCHAR(30)   NOT NULL,
    bet_type    VARCHAR(10)   NOT NULL CHECK (bet_type IN ('Лайв', 'Прематч')),
    bets_count  INTEGER       NOT NULL,
    stake       NUMERIC(12,2) NOT NULL,
    payout      NUMERIC(12,2) NOT NULL,
    PRIMARY KEY (player_id, bet_date, sport, bet_type)
);
CREATE INDEX ix_bets_date ON bets_daily (bet_date);

CREATE TABLE deposits (
    deposit_id   INTEGER       PRIMARY KEY,
    player_id    INTEGER       NOT NULL REFERENCES players,
    deposit_date DATE          NOT NULL,
    amount       NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    method       VARCHAR(30)   NOT NULL
);
CREATE INDEX ix_deposits_player ON deposits (player_id, deposit_date);

CREATE TABLE withdrawals (
    withdrawal_id   INTEGER       PRIMARY KEY,
    player_id       INTEGER       NOT NULL REFERENCES players,
    withdrawal_date DATE          NOT NULL,
    amount          NUMERIC(12,2) NOT NULL
);

CREATE TABLE bonuses (
    bonus_id   INTEGER       PRIMARY KEY,
    player_id  INTEGER       NOT NULL REFERENCES players,
    bonus_date DATE          NOT NULL,
    bonus_type VARCHAR(30)   NOT NULL,
    amount     NUMERIC(12,2) NOT NULL
);

CREATE TABLE marketing_spend (
    month              DATE          NOT NULL,
    acquisition_source VARCHAR(30)   NOT NULL,
    spend              NUMERIC(14,2) NOT NULL,
    PRIMARY KEY (month, acquisition_source)
);
