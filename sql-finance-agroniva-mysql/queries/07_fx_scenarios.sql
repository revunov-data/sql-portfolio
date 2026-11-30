-- 07. Сценарий курса: как изменится валовая прибыль сезона 2025/26 при курсе доллара −10% / +10%
-- Вопрос: насколько бизнес зависит от гривны? (выручка привязана к доллару, затраты — в гривне)
-- Приёмы: таблица сценариев через UNION ALL, CROSS JOIN, пересчёт выручки, итог через WITH ROLLUP
USE agroniva_fin;
WITH sc AS (
    SELECT 'Гривна крепче на 10%' AS scenario, 0.90 AS fx_k
    UNION ALL SELECT 'Базовый (факт)', 1.00
    UNION ALL SELECT 'Гривна слабее на 10%', 1.10
), cogs AS (
    SELECT SUM(l.debit - l.credit) AS cogs
    FROM journal_lines l JOIN journal_entries e ON e.entry_id = l.entry_id
    WHERE l.account_code = '5000' AND e.entry_date BETWEEN '2025-07-01' AND '2026-06-30'
), rev AS (
    SELECT SUM(volume_t * price_usd * fx_rate) AS rev_uah FROM sales_contracts
    WHERE month BETWEEN '2025-07-01' AND '2026-06-01'
)
SELECT sc.scenario,
       ROUND(rev.rev_uah * sc.fx_k / 1e6, 1)                                   AS revenue_mln,
       ROUND((rev.rev_uah * sc.fx_k - cogs.cogs) / 1e6, 1)                     AS gross_profit_mln,
       ROUND(100 * (rev.rev_uah * sc.fx_k - cogs.cogs) / (rev.rev_uah * sc.fx_k), 1) AS gross_margin_pct,
       ROUND((rev.rev_uah * (sc.fx_k - 1)) / 1e6, 1)                           AS profit_impact_mln
FROM sc CROSS JOIN rev CROSS JOIN cogs
ORDER BY sc.fx_k;
-- Себестоимость урожая уже понесена в гривне, поэтому всё изменение курса попадает прямо в прибыль
