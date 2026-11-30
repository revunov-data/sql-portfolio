-- 04. Выполнение плана выручки по магазинам за 2026 год
-- Вопрос: кто не выполняет план и сколько месяцев подряд?
-- Приёмы: JOIN с агрегатом по месяцам, DATE_TRUNC, CASE, COUNT FILTER
SET search_path TO retail;
WITH fact AS (
    SELECT DATE_TRUNC('month', sale_date)::date AS month, store_id, SUM(revenue) AS fact_revenue
    FROM sales_daily
    GROUP BY 1, 2
), pf AS (
    SELECT p.store_id, p.month, f.fact_revenue / p.plan_revenue AS completion
    FROM sales_plan p JOIN fact f USING (month, store_id)
    WHERE p.month >= DATE '2026-01-01'
)
SELECT st.store_name,
       ROUND(100 * SUM(f.fact_revenue) / SUM(p.plan_revenue), 1)        AS completion_pct,
       COUNT(*) FILTER (WHERE pf.completion < 1)                        AS months_below_plan,
       CASE WHEN SUM(f.fact_revenue) / SUM(p.plan_revenue) >= 1    THEN 'План выполнен'
            WHEN SUM(f.fact_revenue) / SUM(p.plan_revenue) >= 0.95 THEN 'Небольшое отставание'
            ELSE 'Зона риска' END                                       AS status
FROM pf
JOIN sales_plan p USING (store_id, month)
JOIN fact f       USING (store_id, month)
JOIN stores st    USING (store_id)
GROUP BY st.store_name
ORDER BY completion_pct;
