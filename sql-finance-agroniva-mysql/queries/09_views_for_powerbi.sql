-- 09. Витрина для Power BI: P&L по культурам и месяцам + пример запроса
-- Вопрос: как отдать BI сегментную отчётность одной таблицей?
-- Приёмы: CREATE VIEW, условная агрегация, COALESCE для «нераспределённых» затрат
USE agroniva_fin;
CREATE OR REPLACE VIEW v_bi_crop_month AS
SELECT m.month, m.season,
       COALESCE(l.crop, 'Общие (не распределено)')                              AS crop,
       SUM(CASE WHEN l.account_code = '4000' THEN l.credit - l.debit ELSE 0 END)  AS revenue,
       SUM(CASE WHEN l.account_code = '5000' THEN l.debit - l.credit ELSE 0 END)  AS cogs,
       SUM(CASE WHEN l.account_code IN ('6100', '6600', '7100', '8000') THEN l.debit - l.credit ELSE 0 END) AS overheads
FROM journal_lines l
JOIN journal_entries e ON e.entry_id = l.entry_id
JOIN v_months m ON m.month = DATE_FORMAT(e.entry_date, '%Y-%m-01') + INTERVAL 0 DAY
WHERE l.account_code >= '4000'
GROUP BY m.month, m.season, COALESCE(l.crop, 'Общие (не распределено)');

SELECT season, crop, ROUND(SUM(revenue - cogs) / 1e6, 1) AS gross_profit_mln
FROM v_bi_crop_month
WHERE season = '2025/26'
GROUP BY season, crop
ORDER BY gross_profit_mln DESC;
