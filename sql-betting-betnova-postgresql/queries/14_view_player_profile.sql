-- 14. Витрина «профиль игрока» для Power BI / CRM
-- Вопрос: как отдать маркетингу одну таблицу со всем важным по игроку?
-- Приёмы: CREATE VIEW, несколько LEFT JOIN к агрегатам, COALESCE, вычисляемый статус
SET search_path TO betting;
CREATE OR REPLACE VIEW v_player_profile AS
WITH b AS (SELECT player_id, MAX(bet_date) AS last_bet, SUM(stake) AS stake, SUM(stake - payout) AS ggr,
                  COUNT(DISTINCT bet_date) AS active_days FROM bets_daily GROUP BY 1),
     d AS (SELECT player_id, SUM(amount) AS deposits, COUNT(*) AS deposit_cnt FROM deposits GROUP BY 1),
     bo AS (SELECT player_id, SUM(amount) AS bonuses FROM bonuses GROUP BY 1)
SELECT p.player_id, p.registered_on, p.acquisition_source, p.reg_channel, p.region,
       2026 - p.birth_year                       AS age,
       f.ftd_date, f.ftd_amount,
       b.last_bet, b.active_days,
       COALESCE(d.deposits, 0)                   AS deposits_total,
       COALESCE(b.stake, 0)                      AS stake_total,
       COALESCE(b.ggr, 0) - COALESCE(bo.bonuses, 0) AS ngr_total,
       CASE WHEN f.player_id IS NULL                       THEN 'Без депозита'
            WHEN DATE '2026-09-30' - b.last_bet <= 30       THEN 'Активный'
            WHEN DATE '2026-09-30' - b.last_bet <= 90       THEN 'Засыпающий'
            ELSE 'Ушедший' END                   AS status
FROM players p
LEFT JOIN v_ftd f USING (player_id)
LEFT JOIN b USING (player_id)
LEFT JOIN d USING (player_id)
LEFT JOIN bo USING (player_id);

SELECT status, COUNT(*) AS players, ROUND(AVG(age)) AS avg_age,
       ROUND(SUM(ngr_total) / 1e3) AS ngr_ths
FROM v_player_profile
GROUP BY status
ORDER BY players DESC;
