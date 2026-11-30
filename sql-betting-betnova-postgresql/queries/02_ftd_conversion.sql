-- 02. Конверсия регистрации в первый депозит (FTD) и время до него по источникам
-- Вопрос: какой канал приводит «живых» игроков и как быстро они платят?
-- Приёмы: LEFT JOIN, COUNT/AVG с CASE, PERCENTILE_CONT для медианы
SET search_path TO betting;
SELECT p.acquisition_source,
       COUNT(*)                                                         AS registrations,
       COUNT(f.player_id)                                               AS depositors,
       ROUND(100.0 * COUNT(f.player_id) / COUNT(*), 1)                  AS conversion_pct,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.ftd_date - p.registered_on) AS median_days_to_ftd,
       ROUND(100.0 * COUNT(*) FILTER (WHERE f.ftd_date = p.registered_on) / NULLIF(COUNT(f.player_id), 0), 1) AS same_day_ftd_pct,
       ROUND(AVG(f.ftd_amount))                                         AS avg_ftd_uah
FROM players p
LEFT JOIN v_ftd f USING (player_id)
GROUP BY p.acquisition_source
ORDER BY conversion_pct DESC;
