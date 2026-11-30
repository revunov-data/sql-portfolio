-- 04. Cash Flow косвенным методом по сезонам 2024/25 и 2025/26
-- Вопрос: почему прибыльное хозяйство живёт на кредитной линии?
-- Приёмы: движение по счетам за период из проводок, сборка CFO/CFI/CFF через UNION ALL, сверка с изменением денег
USE agroniva_fin;
WITH mov AS (
    SELECT m.season, l.account_code,
           SUM(l.debit - l.credit) AS dc,
           SUM(l.debit)            AS debit_turn
    FROM journal_lines l
    JOIN journal_entries e ON e.entry_id = l.entry_id
    JOIN v_months m ON m.month = DATE_FORMAT(e.entry_date, '%Y-%m-01') + INTERVAL 0 DAY
    WHERE e.document_type <> 'Начальные остатки' AND m.season IN ('2024/25', '2025/26')
    GROUP BY m.season, l.account_code
), c AS (
    SELECT season,
           -SUM(CASE WHEN account_code >= '4000' THEN dc END)                  AS net_income,
            SUM(CASE WHEN account_code = '6600' THEN dc END)                   AS depreciation,
           -SUM(CASE WHEN account_code = '1100' THEN dc END)                   AS d_receivables,
           -SUM(CASE WHEN account_code = '1210' THEN dc END)                   AS d_finished_goods,
           -SUM(CASE WHEN account_code = '1250' THEN dc END)                   AS d_crops_in_progress,
           -SUM(CASE WHEN account_code = '2100' THEN dc END)                   AS d_payables,
           -SUM(CASE WHEN account_code = '1500' THEN dc END)                   AS capex,
           -SUM(CASE WHEN account_code = '2500' THEN dc END)                   AS d_credit_line,
           -SUM(CASE WHEN account_code = '3100' THEN debit_turn END)           AS dividends,
            SUM(CASE WHEN account_code = '1010' THEN dc END)                   AS d_cash
    FROM mov GROUP BY season
), r AS (
    SELECT *, net_income + depreciation + d_receivables + d_finished_goods + d_crops_in_progress + d_payables AS cfo,
              capex AS cfi, d_credit_line + dividends AS cff
    FROM c
), lines AS (
    SELECT season, 1 n, 'Чистая прибыль' line, net_income v FROM r
    UNION ALL SELECT season, 2,  '+ Амортизация',                                 depreciation FROM r
    UNION ALL SELECT season, 3,  '− Рост дебиторской задолженности',              d_receivables FROM r
    UNION ALL SELECT season, 4,  '− Рост запасов зерна на складе',                d_finished_goods FROM r
    UNION ALL SELECT season, 5,  '− Рост незавершённого производства (посевы)',   d_crops_in_progress FROM r
    UNION ALL SELECT season, 6,  '+ Рост кредиторской задолженности',             d_payables FROM r
    UNION ALL SELECT season, 7,  'ДЕНЕЖНЫЙ ПОТОК ОТ ОПЕРАЦИОННОЙ ДЕЯТЕЛЬНОСТИ',   cfo FROM r
    UNION ALL SELECT season, 8,  'Покупка техники (CFI)',                         cfi FROM r
    UNION ALL SELECT season, 9,  'Кредитная линия: получение − погашение',        d_credit_line FROM r
    UNION ALL SELECT season, 10, 'Дивиденды',                                     dividends FROM r
    UNION ALL SELECT season, 11, 'ДЕНЕЖНЫЙ ПОТОК ОТ ФИНАНСОВОЙ ДЕЯТЕЛЬНОСТИ',     cff FROM r
    UNION ALL SELECT season, 12, 'ЧИСТОЕ ИЗМЕНЕНИЕ ДЕНЕГ',                        cfo + cfi + cff FROM r
    UNION ALL SELECT season, 13, 'Изменение счёта 1010 (контроль)',               d_cash FROM r
)
SELECT line,
       ROUND(MAX(CASE WHEN season = '2024/25' THEN v END) / 1e6, 1) AS season_2024_25,
       ROUND(MAX(CASE WHEN season = '2025/26' THEN v END) / 1e6, 1) AS season_2025_26
FROM lines
GROUP BY n, line
ORDER BY n;
