-- 05. Сезонность: деньги, кредитная линия и оборотный капитал (зерно + посевы) на конец каждого месяца
-- Вопрос: когда пик потребности в финансировании и хватает ли лимита кредитной линии?
-- Приёмы: сводная по строкам баланса, оконные MAX/MIN по сезону, флаг пика
USE agroniva_fin;
WITH b AS (
    SELECT bm.month_end, vm.season,
           SUM(CASE WHEN report_line = 'Денежные средства'          THEN balance END) AS cash,
           SUM(CASE WHEN report_line = 'Кредитная линия'            THEN balance END) AS credit_line,
           SUM(CASE WHEN report_line = 'Запасы готовой продукции'   THEN balance END) AS grain_stock,
           SUM(CASE WHEN report_line = 'Незавершённое производство' THEN balance END) AS crops_wip
    FROM v_balance_month bm
    JOIN v_months vm ON vm.month_end = bm.month_end
    GROUP BY bm.month_end, vm.season
)
SELECT DATE_FORMAT(month_end, '%Y-%m')                                   AS month,
       season,
       ROUND(cash / 1e6)                                                 AS cash_mln,
       ROUND(credit_line / 1e6)                                          AS credit_line_mln,
       ROUND(grain_stock / 1e6)                                          AS grain_stock_mln,
       ROUND(crops_wip / 1e6)                                            AS crops_wip_mln,
       ROUND((credit_line - cash) / 1e6)                                 AS net_debt_mln,
       IF(credit_line - cash = MAX(credit_line - cash) OVER (PARTITION BY season), '◀ пик долга сезона', '') AS flag
FROM b
ORDER BY month_end;
