-- Вспомогательные представления, на которые опираются запросы
SET search_path TO betting;

-- Первый депозит (FTD) каждого игрока
CREATE OR REPLACE VIEW v_ftd AS
SELECT DISTINCT ON (player_id) player_id, deposit_date AS ftd_date, amount AS ftd_amount
FROM deposits
ORDER BY player_id, deposit_date, deposit_id;

-- Активность игрока по месяцам: оборот, GGR, NGR, депозиты
CREATE OR REPLACE VIEW v_player_month AS
WITH b AS (
    SELECT player_id, DATE_TRUNC('month', bet_date)::date AS month,
           COUNT(DISTINCT bet_date) AS active_days, SUM(stake) AS stake, SUM(stake - payout) AS ggr
    FROM bets_daily GROUP BY 1, 2
), bo AS (
    SELECT player_id, DATE_TRUNC('month', bonus_date)::date AS month, SUM(amount) AS bonus
    FROM bonuses GROUP BY 1, 2
), d AS (
    SELECT player_id, DATE_TRUNC('month', deposit_date)::date AS month, SUM(amount) AS deposits
    FROM deposits GROUP BY 1, 2
)
SELECT b.player_id, b.month, b.active_days, b.stake, b.ggr,
       COALESCE(bo.bonus, 0)          AS bonus,
       b.ggr - COALESCE(bo.bonus, 0)  AS ngr,
       COALESCE(d.deposits, 0)        AS deposits
FROM b
LEFT JOIN bo USING (player_id, month)
LEFT JOIN d  USING (player_id, month);
