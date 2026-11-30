-- 00. Проверка качества данных
-- Вопрос: согласованы ли таблицы между собой?
-- Приёмы: UNION ALL, NOT EXISTS, сравнение дат между таблицами
SET search_path TO betting;
SELECT 'Игроков' AS check_name, COUNT(*)::text AS result FROM players
UNION ALL SELECT 'Период ставок', MIN(bet_date) || ' — ' || MAX(bet_date) FROM bets_daily
UNION ALL SELECT 'Ставки до регистрации (строк)', COUNT(*)::text
          FROM bets_daily b JOIN players p USING (player_id) WHERE b.bet_date < p.registered_on
UNION ALL SELECT 'Ставки без единого депозита (игроков)', COUNT(DISTINCT player_id)::text
          FROM bets_daily b WHERE NOT EXISTS (SELECT 1 FROM deposits d WHERE d.player_id = b.player_id)
UNION ALL SELECT 'Выплата > 10 × ставки (строк)', COUNT(*)::text FROM bets_daily WHERE payout > 10 * stake
UNION ALL SELECT 'Средний hold, %', ROUND(100 * SUM(stake - payout) / SUM(stake), 2)::text FROM bets_daily;
