-- 05. Отчёт о движении денежных средств, косвенный метод (2024, 2025, 9 мес. 2026)
-- Вопрос: почему при прибыли деньги растут медленнее? Куда уходит кэш?
-- Приёмы: движение по счетам за период из проводок (без начальных остатков), сборка CFO/CFI/CFF, сверка с изменением денег
SET search_path TO fin;
WITH mov AS (                                  -- движение по счёту за период, знак «дебет − кредит»
    SELECT per.period, l.account_code,
           SUM(l.debit - l.credit) AS dc, SUM(l.debit) AS debit_turn
    FROM journal_lines l
    JOIN journal_entries e ON e.entry_id = l.entry_id
    JOIN (VALUES ('FY2024', DATE '2024-01-01', DATE '2024-12-31'),
                 ('FY2025', DATE '2025-01-01', DATE '2025-12-31'),
                 ('9M2026', DATE '2026-01-01', DATE '2026-09-30')) per(period, d_from, d_to)
         ON e.entry_date BETWEEN per.d_from AND per.d_to
    WHERE e.document_type <> 'Начальные остатки'
    GROUP BY per.period, l.account_code
), c AS (
    SELECT period,
           -SUM(dc) FILTER (WHERE account_code >= '4000')                    AS net_income,
            SUM(dc) FILTER (WHERE account_code = '6600')                     AS depreciation,
           -SUM(dc) FILTER (WHERE account_code = '1100')                     AS d_receivables,
           -SUM(dc) FILTER (WHERE account_code = '1200')                     AS d_inventory,
           -SUM(dc) FILTER (WHERE account_code = '1300')                     AS d_prepaid,
           -SUM(dc) FILTER (WHERE account_code IN ('2100', '2200', '2300'))  AS d_payables,
           -SUM(dc) FILTER (WHERE account_code = '1500')                     AS capex,
           -SUM(dc) FILTER (WHERE account_code IN ('2500', '3000'))          AS d_debt_capital,
           -SUM(debit_turn) FILTER (WHERE account_code = '3100')             AS dividends,
            SUM(dc) FILTER (WHERE account_code = '1010')                     AS d_cash
    FROM mov GROUP BY period
), r AS (
    SELECT c.*,
           net_income + depreciation + d_receivables + d_inventory + d_prepaid + d_payables AS cfo,
           capex AS cfi,
           d_debt_capital + dividends AS cff
    FROM c
)
SELECT line,
       ROUND(MAX(v) FILTER (WHERE period = 'FY2024') / 1e6, 1) AS fy2024,
       ROUND(MAX(v) FILTER (WHERE period = 'FY2025') / 1e6, 1) AS fy2025,
       ROUND(MAX(v) FILTER (WHERE period = '9M2026') / 1e6, 1) AS m9_2026
FROM r CROSS JOIN LATERAL (VALUES
    (1,  'Чистая прибыль',                               net_income),
    (2,  '+ Амортизация',                                depreciation),
    (3,  '− Рост дебиторской задолженности',             d_receivables),
    (4,  '− Рост запасов',                               d_inventory),
    (5,  '− Рост расходов будущих периодов',             d_prepaid),
    (6,  '+ Рост кредиторской и прочих обязательств',    d_payables),
    (7,  'ДЕНЕЖНЫЙ ПОТОК ОТ ОПЕРАЦИОННОЙ ДЕЯТЕЛЬНОСТИ',  cfo),
    (8,  'Капитальные вложения',                         capex),
    (9,  'ДЕНЕЖНЫЙ ПОТОК ОТ ИНВЕСТИЦИОННОЙ ДЕЯТЕЛЬНОСТИ', cfi),
    (10, 'Получение (погашение) кредита',                d_debt_capital),
    (11, 'Выплата дивидендов',                           dividends),
    (12, 'ДЕНЕЖНЫЙ ПОТОК ОТ ФИНАНСОВОЙ ДЕЯТЕЛЬНОСТИ',    cff),
    (13, 'ЧИСТОЕ ИЗМЕНЕНИЕ ДЕНЕГ (CFO + CFI + CFF)',     cfo + cfi + cff),
    (14, 'Изменение остатка на счёте 1010 (контроль)',   d_cash),
    (15, 'Расхождение',                                  cfo + cfi + cff - d_cash)) x(line_no, line, v)
GROUP BY line_no, line
ORDER BY line_no;
