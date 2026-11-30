-- 10. Подозрение на бонус-абьюз: много бонусов, мало игры, вывод больше депозитов
-- Вопрос: кого отправить на проверку службе безопасности?
-- Приёмы: несколько CTE с агрегатами, HAVING, составной риск-скоринг
SET search_path TO betting;
WITH d AS (SELECT player_id, SUM(amount) AS dep FROM deposits GROUP BY 1),
     w AS (SELECT player_id, SUM(amount) AS wd FROM withdrawals GROUP BY 1),
     b AS (SELECT player_id, SUM(amount) AS bonus, COUNT(*) AS bonus_cnt FROM bonuses GROUP BY 1),
     s AS (SELECT player_id, SUM(stake) AS stake FROM bets_daily GROUP BY 1),
     risk AS (
        SELECT d.player_id, d.dep, COALESCE(w.wd, 0) AS wd, b.bonus, b.bonus_cnt, s.stake,
               (CASE WHEN b.bonus / d.dep > 0.5        THEN 1 ELSE 0 END
              + CASE WHEN COALESCE(w.wd, 0) > d.dep    THEN 1 ELSE 0 END
              + CASE WHEN s.stake / d.dep < 1.5        THEN 1 ELSE 0 END
              + CASE WHEN b.bonus_cnt >= 5             THEN 1 ELSE 0 END) AS risk_score
        FROM d JOIN b USING (player_id) JOIN s USING (player_id) LEFT JOIN w USING (player_id)
     )
SELECT risk_score, COUNT(*) AS players,
       ROUND(SUM(bonus) / 1e3)                     AS bonuses_ths,
       ROUND(AVG(bonus / dep) * 100)               AS avg_bonus_to_deposit_pct,
       ROUND(SUM(wd - dep) FILTER (WHERE wd > dep) / 1e3) AS net_outflow_ths
FROM risk
GROUP BY risk_score
HAVING risk_score >= 1
ORDER BY risk_score DESC;
-- Игроки со скорингом 3–4 — кандидаты на ручную проверку
