-- 11. Регионы и форматы: выручка на м², маржа и рост с подытогами (ROLLUP)
-- Вопрос: какие регионы эффективнее используют площадь?
-- Приёмы: агрегат по магазину в CTE, затем GROUP BY ROLLUP и GROUPING()
SET search_path TO retail;
WITH per_store AS (
    SELECT st.store_id, st.region, st.format, st.sales_area_m2,
           SUM(s.revenue)          FILTER (WHERE s.sale_date BETWEEN '2026-01-01' AND '2026-09-30') AS rev_2026,
           SUM(s.revenue - s.cogs) FILTER (WHERE s.sale_date BETWEEN '2026-01-01' AND '2026-09-30') AS gp_2026,
           SUM(s.revenue)          FILTER (WHERE s.sale_date BETWEEN '2025-01-01' AND '2025-09-30') AS rev_2025
    FROM sales_daily s JOIN stores st USING (store_id)
    GROUP BY st.store_id, st.region, st.format, st.sales_area_m2
)
SELECT CASE WHEN GROUPING(region) = 1 THEN '— Вся сеть' ELSE region END              AS region,
       CASE WHEN GROUPING(region) = 0 AND GROUPING(format) = 1 THEN '— итого регион'
            ELSE format END                                                         AS format,
       COUNT(*)                                                                     AS stores,
       ROUND(SUM(rev_2026) / SUM(sales_area_m2) / 1e3, 1)                           AS rev_per_m2_ths_2026,
       ROUND(100 * SUM(gp_2026) / SUM(rev_2026), 1)                                 AS margin_pct_2026,
       ROUND(100 * (SUM(rev_2026) / SUM(rev_2025) - 1), 1)                          AS growth_pct
FROM per_store
GROUP BY ROLLUP (region, format)
ORDER BY GROUPING(region), region, GROUPING(format), rev_per_m2_ths_2026 DESC;
-- Рост «Запада» завышен открытием Ровно и Хмельницкого в 2025 году — сравнивайте с запросом 03 (LFL)
