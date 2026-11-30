-- 15. Представления для подключения Power BI (слой витрин)
-- Вопрос: как отдать BI готовые показатели, не дублируя логику в DAX?
-- Приёмы: VIEW, MATERIALIZED VIEW, индекс на витрине
SET search_path TO retail;

CREATE OR REPLACE VIEW v_store_month_kpi AS
WITH s AS (
    SELECT store_id, DATE_TRUNC('month', sale_date)::date AS month,
           SUM(revenue) AS revenue, SUM(revenue - cogs) AS gross_profit, SUM(online_revenue) AS online_revenue
    FROM sales_daily GROUP BY 1, 2
), t AS (
    SELECT store_id, DATE_TRUNC('month', visit_date)::date AS month, SUM(receipts) AS receipts, SUM(visitors) AS visitors
    FROM traffic_daily GROUP BY 1, 2
)
SELECT s.month, st.store_name, st.format, st.region,
       s.revenue, s.gross_profit, s.online_revenue, t.receipts, t.visitors, p.plan_revenue,
       s.revenue / NULLIF(t.receipts, 0)      AS avg_check,
       s.revenue / NULLIF(p.plan_revenue, 0)  AS plan_completion
FROM s
JOIN t USING (store_id, month)
JOIN stores st USING (store_id)
LEFT JOIN sales_plan p USING (store_id, month);

DROP MATERIALIZED VIEW IF EXISTS mv_category_month;
CREATE MATERIALIZED VIEW mv_category_month AS
SELECT DATE_TRUNC('month', s.sale_date)::date AS month, c.category_name,
       SUM(s.revenue) AS revenue, SUM(s.revenue - s.cogs) AS gross_profit, SUM(s.units) AS units
FROM sales_daily s JOIN categories c USING (category_id)
GROUP BY 1, 2;
CREATE UNIQUE INDEX ux_mv_category_month ON mv_category_month (month, category_name);
-- Обновление после загрузки новых данных:  REFRESH MATERIALIZED VIEW CONCURRENTLY mv_category_month;

-- Проверка: витрина за последний месяц
SELECT store_name, ROUND(revenue / 1e6, 1) AS revenue_mln, receipts, ROUND(avg_check) AS avg_check,
       ROUND(100 * plan_completion, 1) AS plan_pct
FROM v_store_month_kpi
WHERE month = DATE '2026-09-01'
ORDER BY revenue DESC
LIMIT 5;
