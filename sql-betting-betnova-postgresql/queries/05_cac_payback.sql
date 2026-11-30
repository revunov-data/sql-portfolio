-- 05. Стоимость привлечения (CAC) против LTV за 12 месяцев по каналам
-- Вопрос: какие каналы окупаются, а какие сжигают бюджет?
-- Приёмы: объединение трёх агрегатов, отношение LTV/CAC, CASE-оценка
SET search_path TO betting;
WITH spend AS (
    SELECT acquisition_source, SUM(spend) AS spend
    FROM marketing_spend WHERE month < '2025-09-01' GROUP BY 1
), ftd AS (
    SELECT p.acquisition_source, COUNT(*) AS ftd
    FROM v_ftd f JOIN players p USING (player_id)
    WHERE f.ftd_date < '2025-09-01' GROUP BY 1
), ltv AS (
    SELECT p.acquisition_source,
           SUM(pm.ngr) / COUNT(DISTINCT f.player_id) AS ltv_12m
    FROM v_ftd f JOIN players p USING (player_id)
    LEFT JOIN v_player_month pm ON pm.player_id = f.player_id
         AND pm.month < (DATE_TRUNC('month', f.ftd_date) + INTERVAL '12 months')
    WHERE f.ftd_date < '2025-09-01'
    GROUP BY 1
)
SELECT f.acquisition_source,
       f.ftd,
       ROUND(COALESCE(s.spend, 0) / f.ftd)                         AS cac_uah,
       ROUND(l.ltv_12m)                                            AS ltv_12m_uah,
       ROUND(l.ltv_12m / NULLIF(s.spend / f.ftd, 0), 2)            AS ltv_to_cac,
       CASE WHEN s.spend IS NULL                    THEN 'Бесплатный канал'
            WHEN l.ltv_12m / (s.spend / f.ftd) >= 3 THEN 'Масштабировать'
            WHEN l.ltv_12m / (s.spend / f.ftd) >= 1 THEN 'Окупается'
            ELSE 'Не окупается за год' END                         AS verdict
FROM ftd f JOIN ltv l USING (acquisition_source)
LEFT JOIN spend s USING (acquisition_source)
ORDER BY ltv_to_cac DESC NULLS FIRST;
