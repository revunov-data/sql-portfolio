-- 07. Отток по месяцам: доля игроков, активных в прошлом месяце, но не в текущем
-- Вопрос: растёт ли отток и в каком канале он выше?
-- Приёмы: самосоединение по месяцу через INTERVAL, условные доли
SET search_path TO betting;
SELECT TO_CHAR(prev.month + INTERVAL '1 month', 'YYYY-MM')                                    AS month,
       COUNT(*)                                                                                AS active_prev_month,
       ROUND(100.0 * COUNT(*) FILTER (WHERE cur.player_id IS NULL) / COUNT(*), 1)              AS churn_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE cur.player_id IS NULL AND p.acquisition_source = 'Партнёрки')
             / NULLIF(COUNT(*) FILTER (WHERE p.acquisition_source = 'Партнёрки'), 0), 1)      AS churn_affiliate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE cur.player_id IS NULL AND p.acquisition_source = 'Органика')
             / NULLIF(COUNT(*) FILTER (WHERE p.acquisition_source = 'Органика'), 0), 1)       AS churn_organic_pct
FROM v_player_month prev
JOIN players p USING (player_id)
LEFT JOIN v_player_month cur
       ON cur.player_id = prev.player_id AND cur.month = prev.month + INTERVAL '1 month'
WHERE prev.month BETWEEN '2025-12-01' AND '2026-08-01'
GROUP BY prev.month
ORDER BY prev.month;
