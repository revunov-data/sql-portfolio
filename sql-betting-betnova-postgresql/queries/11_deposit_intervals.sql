-- 11. Интервалы между депозитами и средний чек пополнения по каналам регистрации
-- Вопрос: как часто игроки пополняют счёт и отличается ли это по устройствам?
-- Приёмы: LAG по игроку, вычитание дат, медиана PERCENTILE_CONT
SET search_path TO betting;
WITH d AS (
    SELECT player_id, deposit_date, amount,
           deposit_date - LAG(deposit_date) OVER (PARTITION BY player_id ORDER BY deposit_date, deposit_id) AS days_since_prev
    FROM deposits
)
SELECT p.reg_channel,
       COUNT(DISTINCT d.player_id)                                              AS depositors,
       ROUND(COUNT(*)::numeric / COUNT(DISTINCT d.player_id), 1)                AS deposits_per_player,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY d.days_since_prev)           AS median_days_between,
       ROUND(AVG(d.amount))                                                     AS avg_deposit_uah,
       ROUND(100.0 * COUNT(*) FILTER (WHERE d.days_since_prev <= 7) / NULLIF(COUNT(d.days_since_prev), 0), 1) AS repeat_within_7d_pct
FROM d JOIN players p USING (player_id)
GROUP BY p.reg_channel
ORDER BY deposits_per_player DESC;
