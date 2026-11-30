-- 06. Профиль недели: средняя выручка в день по дням недели и форматам (2026)
-- Вопрос: насколько выходные сильнее будней — под это планируем смены персонала
-- Приёмы: EXTRACT(ISODOW), TO_CHAR, сводная через FILTER (pivot), индекс к среднему
SET search_path TO retail;
WITH d AS (
    SELECT st.format, s.sale_date, EXTRACT(ISODOW FROM s.sale_date)::int AS dow, SUM(s.revenue) AS revenue
    FROM sales_daily s JOIN stores st USING (store_id)
    WHERE s.sale_date >= DATE '2026-01-01' AND st.opened_on < DATE '2025-01-01'
    GROUP BY 1, 2, 3
), a AS (
    SELECT format, dow, AVG(revenue) AS avg_day_revenue FROM d GROUP BY 1, 2
)
SELECT format,
       ROUND(100 * MAX(avg_day_revenue) FILTER (WHERE dow = 1) / AVG(avg_day_revenue)) AS mon_idx,
       ROUND(100 * MAX(avg_day_revenue) FILTER (WHERE dow = 3) / AVG(avg_day_revenue)) AS wed_idx,
       ROUND(100 * MAX(avg_day_revenue) FILTER (WHERE dow = 5) / AVG(avg_day_revenue)) AS fri_idx,
       ROUND(100 * MAX(avg_day_revenue) FILTER (WHERE dow = 6) / AVG(avg_day_revenue)) AS sat_idx,
       ROUND(100 * MAX(avg_day_revenue) FILTER (WHERE dow = 7) / AVG(avg_day_revenue)) AS sun_idx,
       ROUND(AVG(avg_day_revenue) / 1e6, 1)                                            AS avg_day_revenue_mln
FROM a
GROUP BY format
ORDER BY avg_day_revenue_mln DESC;
-- Индекс 100 = средний день недели для формата
