-- 04. ABC-анализ клиентов по выручке 2026 года и рост к 2025 (январь–сентябрь)
-- Вопрос: от кого зависит выручка и кто растёт?
-- Приёмы: накопительная доля SUM() OVER (ORDER BY ... ROWS UNBOUNDED PRECEDING), условная агрегация
USE TransLink;
WITH c AS (
    SELECT client_id,
           SUM(CASE WHEN ship_date BETWEEN '2026-01-01' AND '2026-09-30' THEN revenue END) AS rev_2026,
           SUM(CASE WHEN ship_date BETWEEN '2025-01-01' AND '2025-09-30' THEN revenue END) AS rev_2025
    FROM dbo.shipments
    GROUP BY client_id
), a AS (
    SELECT *, SUM(rev_2026) OVER (ORDER BY rev_2026 DESC ROWS UNBOUNDED PRECEDING) / SUM(rev_2026) OVER () AS cum_share
    FROM c
)
SELECT cl.client_name, cl.industry,
       CAST(a.rev_2026 / 1e6 AS DECIMAL(10,1))                     AS rev_2026_mln,
       CAST(100 * (a.rev_2026 / NULLIF(a.rev_2025, 0) - 1) AS DECIMAL(6,1)) AS growth_pct,
       CAST(100 * a.cum_share AS DECIMAL(5,1))                     AS cum_share_pct,
       CASE WHEN a.cum_share <= 0.8 THEN 'A' WHEN a.cum_share <= 0.95 THEN 'B' ELSE 'C' END AS abc
FROM a
JOIN dbo.clients cl ON cl.client_id = a.client_id
ORDER BY a.rev_2026 DESC;
