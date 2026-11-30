-- 06. Серии опозданий подряд по клиентам (задача «острова»)
-- Вопрос: у каких клиентов было 3+ опоздания подряд — им нужен звонок аккаунт-менеджера
-- Приёмы: разность двух ROW_NUMBER для выделения серий (gaps-and-islands)
USE TransLink;
WITH seq AS (
    SELECT client_id, shipment_id, ship_date, on_time,
           ROW_NUMBER() OVER (PARTITION BY client_id ORDER BY ship_date, shipment_id)
         - ROW_NUMBER() OVER (PARTITION BY client_id, on_time ORDER BY ship_date, shipment_id) AS grp
    FROM dbo.shipments
    WHERE ship_date >= '2026-01-01'
), streaks AS (
    SELECT client_id, grp, COUNT(*) AS streak_len, MIN(ship_date) AS streak_start, MAX(ship_date) AS streak_end
    FROM seq
    WHERE on_time = 0
    GROUP BY client_id, grp
    HAVING COUNT(*) >= 3
)
SELECT cl.client_name,
       COUNT(*)              AS streaks_3plus,
       MAX(st.streak_len)    AS longest_streak,
       MAX(st.streak_end)    AS last_streak_end
FROM streaks st
JOIN dbo.clients cl ON cl.client_id = st.client_id
GROUP BY cl.client_name
ORDER BY longest_streak DESC, streaks_3plus DESC;
