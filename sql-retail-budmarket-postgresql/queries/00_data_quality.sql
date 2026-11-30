-- 00. Проверка качества данных перед анализом
-- Вопрос: полные ли данные, нет ли дыр и аномалий?
-- Приёмы: UNION ALL, агрегаты, NOT EXISTS
SET search_path TO retail;
SELECT 'Период продаж'                       AS check_name, MIN(sale_date)::text || ' — ' || MAX(sale_date)::text AS result FROM sales_daily
UNION ALL
SELECT 'Строк продаж', COUNT(*)::text FROM sales_daily
UNION ALL
SELECT 'Отрицательная маржа (строк)', COUNT(*)::text FROM sales_daily WHERE cogs > revenue
UNION ALL
SELECT 'Онлайн больше выручки (строк)', COUNT(*)::text FROM sales_daily WHERE online_revenue > revenue
UNION ALL
SELECT 'Дни продаж без трафика', COUNT(*)::text
FROM (SELECT DISTINCT sale_date, store_id FROM sales_daily) s
WHERE NOT EXISTS (SELECT 1 FROM traffic_daily t WHERE t.visit_date = s.sale_date AND t.store_id = s.store_id)
UNION ALL
SELECT 'Чеков больше, чем посетителей (дней)', COUNT(*)::text FROM traffic_daily WHERE receipts > visitors;
