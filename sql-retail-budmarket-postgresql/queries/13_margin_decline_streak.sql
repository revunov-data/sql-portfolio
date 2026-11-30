-- 13. Магазины, где валовая маржа падала 3 месяца подряд (2026)
-- Вопрос: где нужно разбираться со скидками и закупочными ценами?
-- Приёмы: LAG по двум шагам, поиск серий
SET search_path TO retail;
WITH m AS (
    SELECT store_id, DATE_TRUNC('month', sale_date)::date AS month,
           SUM(revenue - cogs) / SUM(revenue)              AS margin
    FROM sales_daily
    WHERE sale_date >= DATE '2025-11-01'
    GROUP BY 1, 2
), l AS (
    SELECT *, LAG(margin, 1) OVER w AS m_prev1, LAG(margin, 2) OVER w AS m_prev2, LAG(margin, 3) OVER w AS m_prev3
    FROM m
    WINDOW w AS (PARTITION BY store_id ORDER BY month)
)
SELECT st.store_name,
       TO_CHAR(l.month, 'YYYY-MM')        AS streak_end_month,
       ROUND(100 * l.m_prev3, 1)          AS margin_start_pct,
       ROUND(100 * l.margin, 1)           AS margin_end_pct,
       ROUND(100 * (l.margin - l.m_prev3), 2) AS change_pp
FROM l JOIN stores st USING (store_id)
WHERE l.margin < l.m_prev1 AND l.m_prev1 < l.m_prev2 AND l.m_prev2 < l.m_prev3
  AND l.month >= DATE '2026-02-01'
ORDER BY change_pp;
