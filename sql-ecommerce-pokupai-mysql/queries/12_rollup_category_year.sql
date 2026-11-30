-- 12. Выручка по категориям и годам с подытогами (январь–сентябрь)
-- Вопрос: какие категории растут быстрее магазина в целом?
-- Приёмы: условная агрегация по годам, WITH ROLLUP, GROUPING()
USE pokupai;
SELECT IF(GROUPING(category), '— ИТОГО', category)                                        AS category,
       ROUND(SUM(CASE WHEN YEAR(order_date) = 2025 THEN revenue END) / 1e6, 2)            AS rev_2025_mln,
       ROUND(SUM(CASE WHEN YEAR(order_date) = 2026 THEN revenue END) / 1e6, 2)            AS rev_2026_mln,
       ROUND(100 * (SUM(CASE WHEN YEAR(order_date) = 2026 THEN revenue END)
                  / SUM(CASE WHEN YEAR(order_date) = 2025 THEN revenue END) - 1), 1)      AS growth_pct
FROM v_order_lines
WHERE status = 'delivered' AND MONTH(order_date) <= 9 AND YEAR(order_date) IN (2025, 2026)
GROUP BY category WITH ROLLUP;
