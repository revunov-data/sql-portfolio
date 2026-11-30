-- 03. План-факт P&L по месяцам 2026 года и нарастающим итогом
-- Вопрос: где компания отстаёт от бюджета — в выручке или в расходах?
-- Приёмы: JOIN факта с бюджетом, нарастающий итог SUM() OVER (ORDER BY ...)
SET search_path TO fin;
WITH b AS (
    SELECT month,
           SUM(amount) FILTER (WHERE account_code = '4000')                     AS b_rev,
           SUM(amount) FILTER (WHERE account_code = '5000')                     AS b_cogs,
           SUM(amount) FILTER (WHERE account_code BETWEEN '6100' AND '6500')    AS b_opex
    FROM budget_pnl GROUP BY month
), f AS (
    SELECT p.month, p.revenue, p.revenue - p.cogs - p.opex AS ebitda,
           b.b_rev, b.b_rev - b.b_cogs - b.b_opex AS b_ebitda
    FROM v_pnl_month p JOIN b USING (month)
    WHERE p.month >= DATE '2026-01-01'
)
SELECT TO_CHAR(month, 'YYYY-MM')                                       AS month,
       ROUND(revenue / 1e6, 1)                                          AS revenue_mln,
       ROUND(b_rev / 1e6, 1)                                            AS budget_revenue_mln,
       ROUND(100 * (revenue / b_rev - 1), 1)                            AS revenue_var_pct,
       ROUND(ebitda / 1e6, 1)                                           AS ebitda_mln,
       ROUND(b_ebitda / 1e6, 1)                                         AS budget_ebitda_mln,
       ROUND(SUM(ebitda) OVER w / 1e6, 1)                               AS ebitda_ytd_mln,
       ROUND(100 * (SUM(ebitda) OVER w / SUM(b_ebitda) OVER w - 1), 1)  AS ebitda_ytd_var_pct
FROM f
WINDOW w AS (ORDER BY month ROWS UNBOUNDED PRECEDING)
ORDER BY month;
