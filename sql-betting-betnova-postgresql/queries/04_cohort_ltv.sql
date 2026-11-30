-- 04. LTV по источникам: накопленный NGR на игрока за 3, 6 и 12 месяцев жизни
-- Вопрос: сколько денег приносит игрок из каждого канала?
-- Приёмы: CTE, накопление через условную сумму, ограничение «созревших» когорт
SET search_path TO betting;
WITH life AS (
    SELECT p.acquisition_source, f.player_id, f.ftd_date, pm.ngr,
           (EXTRACT(YEAR FROM AGE(pm.month, DATE_TRUNC('month', f.ftd_date))) * 12
            + EXTRACT(MONTH FROM AGE(pm.month, DATE_TRUNC('month', f.ftd_date))))::int AS m
    FROM v_ftd f
    JOIN players p USING (player_id)
    LEFT JOIN v_player_month pm USING (player_id)
)
SELECT acquisition_source,
       ROUND(SUM(ngr) FILTER (WHERE m < 3)  / COUNT(DISTINCT player_id) FILTER (WHERE ftd_date < '2026-06-01')) AS ltv_3m,
       ROUND(SUM(ngr) FILTER (WHERE m < 6  AND ftd_date < '2026-03-01') / COUNT(DISTINCT player_id) FILTER (WHERE ftd_date < '2026-03-01')) AS ltv_6m,
       ROUND(SUM(ngr) FILTER (WHERE m < 12 AND ftd_date < '2025-09-01') / COUNT(DISTINCT player_id) FILTER (WHERE ftd_date < '2025-09-01')) AS ltv_12m
FROM life
GROUP BY acquisition_source
ORDER BY ltv_12m DESC;
-- В расчёт берутся только когорты, у которых прошло нужное число месяцев («созревшие»)
