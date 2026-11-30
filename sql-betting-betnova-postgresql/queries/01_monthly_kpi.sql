-- 01. Месячные KPI: активные игроки (MAU), новые депозиторы, оборот, GGR, NGR (2026)
-- Вопрос: как растёт база и деньги месяц к месяцу?
-- Приёмы: JOIN нескольких агрегатов по месяцу, LAG для прироста
SET search_path TO betting;
WITH pm AS (
    SELECT month, COUNT(*) AS mau, SUM(stake) AS stake, SUM(ggr) AS ggr, SUM(ngr) AS ngr
    FROM v_player_month GROUP BY month
), f AS (
    SELECT DATE_TRUNC('month', ftd_date)::date AS month, COUNT(*) AS new_depositors FROM v_ftd GROUP BY 1
)
SELECT TO_CHAR(pm.month, 'YYYY-MM')                                      AS month,
       pm.mau, f.new_depositors,
       ROUND(pm.stake / 1e6, 2)                                          AS stake_mln,
       ROUND(pm.ggr / 1e3)                                               AS ggr_ths,
       ROUND(pm.ngr / 1e3)                                               AS ngr_ths,
       ROUND(100.0 * (pm.mau::numeric / LAG(pm.mau) OVER (ORDER BY pm.month) - 1), 1) AS mau_mom_pct
FROM pm LEFT JOIN f USING (month)
WHERE pm.month >= DATE '2026-01-01'
ORDER BY pm.month;
