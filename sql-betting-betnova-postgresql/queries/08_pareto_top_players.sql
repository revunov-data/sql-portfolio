-- 08. Концентрация выручки: какую долю GGR дают топ-1%, топ-10% игроков (2026)
-- Вопрос: насколько бизнес зависит от VIP-игроков?
-- Приёмы: NTILE(100), накопительные доли, итог через GROUPING SETS
SET search_path TO betting;
WITH g AS (
    SELECT player_id, SUM(ggr) AS ggr FROM v_player_month
    WHERE month >= DATE '2026-01-01' GROUP BY player_id
), pct AS (
    SELECT *, NTILE(100) OVER (ORDER BY ggr DESC) AS percentile FROM g
)
SELECT CASE WHEN percentile = 1 THEN '1. Топ-1%'
            WHEN percentile <= 10 THEN '2. Топ 2–10%'
            WHEN percentile <= 50 THEN '3. 11–50%'
            ELSE '4. Остальные 50%' END                       AS player_group,
       COUNT(*)                                              AS players,
       ROUND(SUM(ggr) / 1e3)                                 AS ggr_ths,
       ROUND(100 * SUM(ggr) / SUM(SUM(ggr)) OVER (), 1)      AS ggr_share_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE ggr < 0) / COUNT(*), 1) AS winners_pct
FROM pct
GROUP BY 1
ORDER BY 1;
-- winners_pct — доля игроков группы, которые за год в плюсе (GGR < 0 для компании)
