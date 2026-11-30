-- 12. Реактивация: игроки, вернувшиеся после паузы 60+ дней (задача «пропуски и острова»)
-- Вопрос: сколько «спящих» возвращается сами и сколько они приносят?
-- Приёмы: LAG по датам активности, разметка сессий, gaps-and-islands
SET search_path TO betting;
WITH days AS (
    SELECT DISTINCT player_id, bet_date FROM bets_daily
), g AS (
    SELECT player_id, bet_date,
           bet_date - LAG(bet_date) OVER (PARTITION BY player_id ORDER BY bet_date) AS gap
    FROM days
), returns AS (
    SELECT player_id, bet_date AS returned_on, gap FROM g WHERE gap >= 60
), after AS (
    SELECT r.player_id, r.returned_on, r.gap,
           SUM(b.stake - b.payout) AS ggr_90d_after
    FROM returns r
    JOIN bets_daily b ON b.player_id = r.player_id
                     AND b.bet_date BETWEEN r.returned_on AND r.returned_on + 89
    GROUP BY r.player_id, r.returned_on, r.gap
)
SELECT CASE WHEN gap < 120 THEN '60–119 дней'
            ELSE '120+ дней' END                AS pause_length,
       COUNT(*)                                 AS returns,
       COUNT(DISTINCT player_id)                AS players,
       ROUND(AVG(ggr_90d_after))                AS avg_ggr_90d_after_uah,
       ROUND(SUM(ggr_90d_after) / 1e3)          AS total_ggr_ths
FROM after
GROUP BY 1
ORDER BY MIN(gap);
