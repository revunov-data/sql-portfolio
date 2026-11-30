-- 14. Магазин против медианы своего формата: выручка на м² и квартиль (2026)
-- Вопрос: какие магазины отстают от «нормы» своего формата по отдаче с площади?
-- Приёмы: PERCENTILE_CONT (медиана), NTILE, JOIN к агрегату по формату
SET search_path TO retail;
WITH s AS (
    SELECT st.store_name, st.format, SUM(sd.revenue) / st.sales_area_m2 AS rev_per_m2,
           SUM(sd.revenue - sd.cogs) / SUM(sd.revenue)                 AS margin
    FROM sales_daily sd JOIN stores st USING (store_id)
    WHERE sd.sale_date >= DATE '2026-01-01' AND st.opened_on < DATE '2025-01-01'
    GROUP BY st.store_name, st.format, st.sales_area_m2
), med AS (
    SELECT format, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rev_per_m2) AS median_rev_per_m2
    FROM s GROUP BY format
)
SELECT s.store_name, s.format,
       ROUND(s.rev_per_m2)                                       AS rev_per_m2,
       ROUND(m.median_rev_per_m2::numeric)                       AS format_median,
       ROUND(100 * (s.rev_per_m2 / m.median_rev_per_m2::numeric - 1), 1) AS vs_median_pct,
       ROUND(100 * s.margin, 1)                                  AS margin_pct,
       NTILE(4) OVER (ORDER BY s.rev_per_m2 DESC)                AS network_quartile
FROM s JOIN med m USING (format)
ORDER BY vs_median_pct;
