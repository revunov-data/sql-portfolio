-- 02. Отчёт о прибылях и убытках: 2024, 2025, 9 мес. 2025 и 9 мес. 2026
-- Вопрос: как менялись выручка, маржа, EBITDA и чистая прибыль?
-- Приёмы: агрегаты по периодам, «разворот» столбцов в строки через CROSS JOIN LATERAL (VALUES ...)
SET search_path TO fin;
WITH p AS (
    SELECT period, SUM(revenue) AS rev, SUM(cogs) AS cogs, SUM(opex) AS opex, SUM(depreciation) AS dep,
           SUM(interest) AS intr, SUM(income_tax) AS tax
    FROM v_pnl_month
    CROSS JOIN LATERAL (VALUES
        (CASE WHEN EXTRACT(YEAR FROM month) = 2024 THEN 'FY2024' END),
        (CASE WHEN EXTRACT(YEAR FROM month) = 2025 THEN 'FY2025' END),
        (CASE WHEN month BETWEEN '2025-01-01' AND '2025-09-01' THEN '9M2025' END),
        (CASE WHEN month BETWEEN '2026-01-01' AND '2026-09-01' THEN '9M2026' END)) v(period)
    WHERE period IS NOT NULL
    GROUP BY period
), lines AS (
    SELECT period, line_no, line, value
    FROM p CROSS JOIN LATERAL (VALUES
        (1, 'Выручка',                          rev),
        (2, 'Себестоимость продаж',             -cogs),
        (3, 'Валовая прибыль',                  rev - cogs),
        (4, 'Операционные расходы',             -opex),
        (5, 'EBITDA',                           rev - cogs - opex),
        (6, 'Амортизация',                      -dep),
        (7, 'Операционная прибыль (EBIT)',      rev - cogs - opex - dep),
        (8, 'Процентные расходы',               -intr),
        (9, 'Прибыль до налогообложения',       rev - cogs - opex - dep - intr),
        (10, 'Налог на прибыль',                -tax),
        (11, 'Чистая прибыль',                  rev - cogs - opex - dep - intr - tax),
        (12, 'Валовая маржа, %',                100 * (rev - cogs) / rev),
        (13, 'Маржа EBITDA, %',                 100 * (rev - cogs - opex) / rev),
        (14, 'Чистая маржа, %',                 100 * (rev - cogs - opex - dep - intr - tax) / rev)) x(line_no, line, value)
)
SELECT line,
       ROUND(MAX(value) FILTER (WHERE period = 'FY2024') / CASE WHEN line_no <= 11 THEN 1e6 ELSE 1 END, 1) AS fy2024,
       ROUND(MAX(value) FILTER (WHERE period = 'FY2025') / CASE WHEN line_no <= 11 THEN 1e6 ELSE 1 END, 1) AS fy2025,
       ROUND(MAX(value) FILTER (WHERE period = '9M2025') / CASE WHEN line_no <= 11 THEN 1e6 ELSE 1 END, 1) AS m9_2025,
       ROUND(MAX(value) FILTER (WHERE period = '9M2026') / CASE WHEN line_no <= 11 THEN 1e6 ELSE 1 END, 1) AS m9_2026,
       CASE WHEN line_no <= 11
            THEN ROUND(100 * (MAX(value) FILTER (WHERE period = '9M2026') / NULLIF(MAX(value) FILTER (WHERE period = '9M2025'), 0) - 1), 1)
       END AS change_pct
FROM lines
GROUP BY line_no, line
ORDER BY line_no;
-- Суммы — млн грн; строки 12–14 — проценты
