-- 12. Выход новых магазинов на «зрелую» выручку
-- Вопрос: за сколько месяцев новый магазин догоняет сопоставимые по выручке на м²?
-- Приёмы: AGE / месяцы с открытия, сравнение со средним по формату через подзапрос
SET search_path TO retail;
WITH m AS (
    SELECT st.store_id, st.store_name, st.format, st.opened_on,
           DATE_TRUNC('month', s.sale_date)::date        AS month,
           SUM(s.revenue) / st.sales_area_m2            AS rev_per_m2
    FROM sales_daily s JOIN stores st USING (store_id)
    GROUP BY st.store_id, st.store_name, st.format, st.opened_on, st.sales_area_m2, DATE_TRUNC('month', s.sale_date)
), mature AS (
    SELECT format, month, AVG(rev_per_m2) AS mature_rev_per_m2
    FROM m
    WHERE opened_on < DATE '2025-01-01'
    GROUP BY format, month
)
SELECT m.store_name,
       TO_CHAR(m.month, 'YYYY-MM')                                                   AS month,
       (EXTRACT(YEAR FROM AGE(m.month, DATE_TRUNC('month', m.opened_on))) * 12
        + EXTRACT(MONTH FROM AGE(m.month, DATE_TRUNC('month', m.opened_on))))::int AS months_open,
       ROUND(m.rev_per_m2)                                                           AS rev_per_m2,
       ROUND(mt.mature_rev_per_m2)                                                   AS mature_avg_per_m2,
       ROUND(100 * m.rev_per_m2 / mt.mature_rev_per_m2)                              AS pct_of_mature
FROM m JOIN mature mt USING (format, month)
WHERE m.opened_on >= DATE '2025-01-01'
ORDER BY m.store_name, m.month;
