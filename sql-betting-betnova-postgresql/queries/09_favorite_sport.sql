-- 09. Любимый вид спорта игрока и маржа компании по видам спорта
-- Вопрос: на чём «сидят» игроки и где компания зарабатывает больше?
-- Приёмы: ROW_NUMBER для выбора моды, JOIN агрегатов
SET search_path TO betting;
WITH ps AS (
    SELECT player_id, sport, SUM(stake) AS stake,
           ROW_NUMBER() OVER (PARTITION BY player_id ORDER BY SUM(stake) DESC) AS rn
    FROM bets_daily GROUP BY player_id, sport
), fav AS (
    SELECT sport, COUNT(*) AS players_favorite FROM ps WHERE rn = 1 GROUP BY sport
), hold AS (
    SELECT sport,
           SUM(stake) AS stake,
           SUM(stake - payout) / SUM(stake)                                                          AS hold,
           SUM(stake - payout) FILTER (WHERE bet_type = 'Лайв') / SUM(stake) FILTER (WHERE bet_type = 'Лайв') AS hold_live
    FROM bets_daily GROUP BY sport
)
SELECT h.sport, f.players_favorite,
       ROUND(100.0 * f.players_favorite / SUM(f.players_favorite) OVER (), 1) AS players_pct,
       ROUND(h.stake / 1e6, 1)       AS stake_mln,
       ROUND(100 * h.hold, 2)        AS hold_pct,
       ROUND(100 * h.hold_live, 2)   AS hold_live_pct
FROM hold h JOIN fav f USING (sport)
ORDER BY players_favorite DESC;
