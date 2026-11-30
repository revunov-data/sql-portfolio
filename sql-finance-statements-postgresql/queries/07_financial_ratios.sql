-- 07. Финансовые коэффициенты по кварталам: ликвидность, долг, рентабельность, оборачиваемость
-- Вопрос: насколько компания устойчива и эффективна, и куда движутся показатели?
-- Приёмы: показатели за последние 12 месяцев (LTM) через оконную рамку, сводная баланса по строкам, NULLIF
SET search_path TO fin;
WITH pnl AS (
    SELECT month,
           SUM(revenue)                     OVER w AS rev_ltm,
           SUM(cogs)                        OVER w AS cogs_ltm,
           SUM(revenue - cogs - opex)       OVER w AS ebitda_ltm,
           SUM(revenue - cogs - opex - depreciation - interest - income_tax) OVER w AS ni_ltm,
           COUNT(*)                         OVER w AS months_in_window
    FROM v_pnl_month
    WINDOW w AS (ORDER BY month ROWS BETWEEN 11 PRECEDING AND CURRENT ROW)
), bs AS (
    SELECT month_end,
           SUM(balance) FILTER (WHERE report_line = 'Денежные средства')            AS cash,
           SUM(balance) FILTER (WHERE report_line = 'Дебиторская задолженность')    AS ar,
           SUM(balance) FILTER (WHERE report_line = 'Товарные запасы')              AS inv,
           SUM(balance) FILTER (WHERE account_type = 'Актив')                       AS assets,
           SUM(balance) FILTER (WHERE report_line IN ('Кредиторская задолженность', 'Задолженность по зарплате',
                                                      'Налог на прибыль к уплате')) AS current_liab,
           SUM(balance) FILTER (WHERE report_line = 'Кредиторская задолженность')   AS ap,
           SUM(balance) FILTER (WHERE report_line = 'Банковский кредит')            AS debt,
           SUM(balance) FILTER (WHERE account_type = 'Капитал')                     AS equity
    FROM v_balance_month GROUP BY month_end
)
SELECT TO_CHAR(b.month_end, 'YYYY-"Q"Q')                                          AS quarter,
       ROUND((b.cash + b.ar + b.inv) / b.current_liab, 2)                        AS current_ratio,
       ROUND((b.cash + b.ar) / b.current_liab, 2)                                AS quick_ratio,
       ROUND(b.debt / b.equity, 2)                                               AS debt_to_equity,
       ROUND((b.debt - b.cash) / p.ebitda_ltm, 2)                                AS net_debt_to_ebitda,
       ROUND(100 * p.ni_ltm / b.equity, 1)                                       AS roe_ltm_pct,
       ROUND(365 * b.ar  / p.rev_ltm)                                            AS dso_days,
       ROUND(365 * b.inv / p.cogs_ltm)                                           AS dio_days,
       ROUND(365 * b.ap  / p.cogs_ltm)                                           AS dpo_days,
       ROUND(365 * b.ar / p.rev_ltm + 365 * b.inv / p.cogs_ltm - 365 * b.ap / p.cogs_ltm) AS cash_conversion_cycle_days
FROM bs b
JOIN pnl p ON p.month = DATE_TRUNC('month', b.month_end)::date
WHERE EXTRACT(MONTH FROM b.month_end) IN (3, 6, 9, 12) AND p.months_in_window = 12
ORDER BY b.month_end;
-- Коэффициенты считаются с момента, когда накоплено 12 месяцев истории (LTM)
