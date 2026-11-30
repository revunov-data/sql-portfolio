-- 07. Сезонность категорий: доля каждого месяца в годовой выручке (2025, полный год)
-- Вопрос: когда пик у «Сада и огорода» и стройматериалов — под это планируем закупки
-- Приёмы: окно с PARTITION BY, сводная таблица месяцев через FILTER
SET search_path TO retail;
WITH m AS (
    SELECT cat.category_name, EXTRACT(MONTH FROM s.sale_date)::int AS mon, SUM(s.revenue) AS revenue
    FROM sales_daily s JOIN categories cat USING (category_id)
    WHERE s.sale_date BETWEEN '2025-01-01' AND '2025-12-31'
    GROUP BY 1, 2
), sh AS (
    SELECT category_name, mon, 100 * revenue / SUM(revenue) OVER (PARTITION BY category_name) AS pct
    FROM m
)
SELECT category_name,
       ROUND(MAX(pct) FILTER (WHERE mon = 1), 1)  AS jan, ROUND(MAX(pct) FILTER (WHERE mon = 3), 1)  AS mar,
       ROUND(MAX(pct) FILTER (WHERE mon = 4), 1)  AS apr, ROUND(MAX(pct) FILTER (WHERE mon = 5), 1)  AS may,
       ROUND(MAX(pct) FILTER (WHERE mon = 7), 1)  AS jul, ROUND(MAX(pct) FILTER (WHERE mon = 11), 1) AS nov,
       ROUND(MAX(pct) FILTER (WHERE mon = 12), 1) AS dec,
       (ARRAY_AGG(mon ORDER BY pct DESC))[1]      AS peak_month
FROM sh
GROUP BY category_name
ORDER BY MAX(pct) DESC;
