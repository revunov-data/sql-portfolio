-- 10. Сводная: выручка по услугам и кварталам (оператор PIVOT)
-- Вопрос: какие услуги растут быстрее?
-- Приёмы: PIVOT, DATEPART(QUARTER), конкатенация строк
USE TransLink;
SELECT service, [2025-Q1], [2025-Q2], [2025-Q3], [2025-Q4], [2026-Q1], [2026-Q2], [2026-Q3]
FROM (
    SELECT service,
           CAST(YEAR(ship_date) AS CHAR(4)) + '-Q' + CAST(DATEPART(QUARTER, ship_date) AS CHAR(1)) AS qtr,
           revenue / 1e6 AS revenue_mln
    FROM dbo.shipments
) src
PIVOT (SUM(revenue_mln) FOR qtr IN ([2025-Q1], [2025-Q2], [2025-Q3], [2025-Q4], [2026-Q1], [2026-Q2], [2026-Q3])) p
ORDER BY [2026-Q3] DESC;
