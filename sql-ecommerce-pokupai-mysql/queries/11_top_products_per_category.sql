-- 11. Топ-3 товара в каждой категории по выручке 2026 года
-- Вопрос: что ставить на главную страницу категорий?
-- Приёмы: ROW_NUMBER() OVER (PARTITION BY ...), фильтр по номеру в подзапросе
USE pokupai;
SELECT category, rn AS place, product_name, brand, revenue_ths, units
FROM (
    SELECT category, product_name, brand,
           ROUND(SUM(revenue) / 1e3)  AS revenue_ths,
           SUM(quantity)             AS units,
           ROW_NUMBER() OVER (PARTITION BY category ORDER BY SUM(revenue) DESC) AS rn
    FROM v_order_lines
    WHERE status = 'delivered' AND order_date >= '2026-01-01'
    GROUP BY category, product_name, brand
) t
WHERE rn <= 3
ORDER BY category, rn;
