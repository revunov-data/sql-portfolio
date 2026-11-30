-- 03. Когортное удержание: доля игроков когорты, сделавших ставку на N-й месяц после FTD
-- Вопрос: сколько игроков остаётся через 1, 3, 6 и 12 месяцев?
-- Приёмы: когортный анализ, разница месяцев через AGE, сводная через FILTER
SET search_path TO betting;
WITH c AS (
    SELECT f.player_id, DATE_TRUNC('month', f.ftd_date)::date AS cohort FROM v_ftd f
), act AS (
    SELECT c.cohort, c.player_id,
           (EXTRACT(YEAR FROM AGE(pm.month, c.cohort)) * 12 + EXTRACT(MONTH FROM AGE(pm.month, c.cohort)))::int AS m
    FROM c JOIN v_player_month pm USING (player_id)
), sizes AS (
    SELECT cohort, COUNT(*) AS cohort_size FROM c GROUP BY cohort
)
SELECT TO_CHAR(a.cohort, 'YYYY-MM') AS cohort, s.cohort_size,
       ROUND(100.0 * COUNT(DISTINCT a.player_id) FILTER (WHERE m = 1)  / s.cohort_size, 1) AS m1,
       ROUND(100.0 * COUNT(DISTINCT a.player_id) FILTER (WHERE m = 2)  / s.cohort_size, 1) AS m2,
       ROUND(100.0 * COUNT(DISTINCT a.player_id) FILTER (WHERE m = 3)  / s.cohort_size, 1) AS m3,
       ROUND(100.0 * COUNT(DISTINCT a.player_id) FILTER (WHERE m = 6)  / s.cohort_size, 1) AS m6,
       ROUND(100.0 * COUNT(DISTINCT a.player_id) FILTER (WHERE m = 12) / s.cohort_size, 1) AS m12
FROM act a JOIN sizes s USING (cohort)
WHERE a.cohort BETWEEN '2024-01-01' AND '2025-09-01'
  AND EXTRACT(MONTH FROM a.cohort) IN (1, 4, 7, 10)          -- квартальные когорты для компактности
GROUP BY a.cohort, s.cohort_size
ORDER BY a.cohort;
