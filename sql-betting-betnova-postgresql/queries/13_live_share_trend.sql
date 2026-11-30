-- 13. Доля лайв-ставок по кварталам и вклад лайва в GGR
-- Вопрос: смещаются ли игроки в лайв и что это значит для маржи?
-- Приёмы: DATE_TRUNC('quarter'), доли через FILTER, LAG для изменения
SET search_path TO betting;
WITH q AS (
    SELECT DATE_TRUNC('quarter', bet_date)::date AS qtr,
           SUM(stake) FILTER (WHERE bet_type = 'Лайв') / SUM(stake)                              AS live_stake_share,
           SUM(stake - payout) FILTER (WHERE bet_type = 'Лайв') / SUM(stake - payout)           AS live_ggr_share,
           SUM(stake - payout) / SUM(stake)                                                     AS hold
    FROM bets_daily GROUP BY 1
)
SELECT TO_CHAR(qtr, 'YYYY') || '-Q' || EXTRACT(QUARTER FROM qtr) AS quarter,
       ROUND(100 * live_stake_share, 1)                        AS live_stake_share_pct,
       ROUND(100 * live_ggr_share, 1)                          AS live_ggr_share_pct,
       ROUND(100 * hold, 2)                                    AS hold_pct,
       ROUND(100 * (live_stake_share - LAG(live_stake_share) OVER (ORDER BY qtr)), 1) AS live_share_change_pp
FROM q
ORDER BY qtr;
