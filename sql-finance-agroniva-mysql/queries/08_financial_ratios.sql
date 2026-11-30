-- 08. Финансовые коэффициенты на конец кварталов: ликвидность, долговая нагрузка, рентабельность
-- Вопрос: выдержит ли компания неурожайный год?
-- Приёмы: LTM-суммы оконной рамкой ROWS 11 PRECEDING, сводная баланса, NULLIF
USE agroniva_fin;
WITH p AS (
    SELECT month,
           SUM(revenue - cogs - overheads)                                         OVER w AS ebitda_ltm,
           SUM(revenue - cogs - overheads - depreciation - interest - single_tax)  OVER w AS ni_ltm,
           SUM(interest)                                                           OVER w AS interest_ltm,
           COUNT(*)                                                                OVER w AS n
    FROM v_pnl_month
    WINDOW w AS (ORDER BY month ROWS BETWEEN 11 PRECEDING AND CURRENT ROW)
), b AS (
    SELECT month_end,
           SUM(CASE WHEN report_line = 'Денежные средства' THEN balance END)                                  AS cash,
           SUM(CASE WHEN report_line IN ('Денежные средства', 'Дебиторская задолженность',
                                         'Запасы готовой продукции', 'Незавершённое производство') THEN balance END) AS current_assets,
           SUM(CASE WHEN account_type = 'Обязательство' THEN balance END)                                     AS liabilities,
           SUM(CASE WHEN report_line = 'Кредитная линия' THEN balance END)                                    AS debt,
           SUM(CASE WHEN account_type = 'Капитал' THEN balance END)                                           AS equity
    FROM v_balance_month GROUP BY month_end
)
SELECT DATE_FORMAT(b.month_end, '%Y-%m')                     AS quarter_end,
       ROUND(b.current_assets / b.liabilities, 2)            AS current_ratio,
       ROUND(b.debt / b.equity, 2)                           AS debt_to_equity,
       ROUND((b.debt - b.cash) / p.ebitda_ltm, 2)            AS net_debt_to_ebitda,
       ROUND(p.ebitda_ltm / NULLIF(p.interest_ltm, 0), 1)    AS interest_coverage,
       ROUND(100 * p.ni_ltm / b.equity, 1)                   AS roe_ltm_pct
FROM b
JOIN p ON p.month = DATE_FORMAT(b.month_end, '%Y-%m-01') + INTERVAL 0 DAY
WHERE MONTH(b.month_end) IN (3, 6, 9, 12) AND p.n = 12
ORDER BY b.month_end;
