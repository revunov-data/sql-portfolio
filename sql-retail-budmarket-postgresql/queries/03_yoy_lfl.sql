-- 03. Рост выручки к прошлому году по магазинам и like-for-like
-- Вопрос: кто растёт быстрее сети, и каков рост без учёта новых магазинов?
-- Приёмы: условная агрегация (FILTER), CASE, итог через GROUPING SETS
SET search_path TO retail;
WITH y AS (
    SELECT st.store_name,
           CASE WHEN st.opened_on < DATE '2025-01-01' THEN 'Сопоставимый (LFL)' ELSE 'Новый' END AS store_type,
           SUM(s.revenue) FILTER (WHERE s.sale_date BETWEEN '2025-01-01' AND '2025-09-30') AS rev_2025,
           SUM(s.revenue) FILTER (WHERE s.sale_date BETWEEN '2026-01-01' AND '2026-09-30') AS rev_2026
    FROM sales_daily s JOIN stores st USING (store_id)
    GROUP BY st.store_name, st.opened_on
)
SELECT COALESCE(store_name, '— ИТОГО: ' || COALESCE(store_type, 'вся сеть')) AS store,
       CASE WHEN GROUPING(store_name) = 0 THEN store_type END              AS store_type,
       ROUND(SUM(rev_2025) / 1e6, 1)                                      AS rev_2025_mln,
       ROUND(SUM(rev_2026) / 1e6, 1)                                      AS rev_2026_mln,
       ROUND(100 * (SUM(rev_2026) / NULLIF(SUM(rev_2025), 0) - 1), 1)     AS growth_pct
FROM y
GROUP BY GROUPING SETS ((store_name, store_type), (store_type), ())
ORDER BY GROUPING(store_name), growth_pct DESC NULLS LAST;
