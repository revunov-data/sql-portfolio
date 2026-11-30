-- 10. Оборачиваемость запасов по категориям на конец сентября 2026
-- Вопрос: где «заморожены» деньги в товаре?
-- Приёмы: JOIN снимка остатков с потоком продаж, деление на дни, CASE-сигнал
SET search_path TO retail;
WITH stock AS (
    SELECT category_id, SUM(stock_value) AS stock_value
    FROM stock_month_end
    WHERE month = DATE '2026-09-01'
    GROUP BY category_id
), cogs AS (
    SELECT category_id, SUM(cogs) / 92.0 AS cogs_per_day          -- июль–сентябрь, 92 дня
    FROM sales_daily
    WHERE sale_date BETWEEN '2026-07-01' AND '2026-09-30'
    GROUP BY category_id
)
SELECT c.category_name,
       ROUND(s.stock_value / 1e6, 1)                 AS stock_mln,
       ROUND(s.stock_value / g.cogs_per_day)         AS turnover_days,
       CASE WHEN s.stock_value / g.cogs_per_day > 90 THEN 'Избыточный запас'
            WHEN s.stock_value / g.cogs_per_day < 30 THEN 'Риск дефицита'
            ELSE 'Норма' END                         AS signal
FROM stock s JOIN cogs g USING (category_id) JOIN categories c USING (category_id)
ORDER BY turnover_days DESC;
