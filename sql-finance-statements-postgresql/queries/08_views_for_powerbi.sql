-- 08. Витрины для Power BI: P&L, баланс и Cash Flow помесячно в «длинном» формате
-- Вопрос: как подключить три формы к BI, чтобы логика оставалась в базе, а не дублировалась в DAX?
-- Приёмы: CREATE VIEW, UNION ALL, «длинный» формат (период × строка × значение), оконный LAG для изменений баланса
SET search_path TO fin;

CREATE OR REPLACE VIEW v_bi_pnl AS
SELECT month, line_no, line, value
FROM v_pnl_month CROSS JOIN LATERAL (VALUES
    (1, 'Выручка', revenue), (2, 'Себестоимость продаж', -cogs), (3, 'Валовая прибыль', revenue - cogs),
    (4, 'Операционные расходы', -opex), (5, 'EBITDA', revenue - cogs - opex), (6, 'Амортизация', -depreciation),
    (7, 'EBIT', revenue - cogs - opex - depreciation), (8, 'Процентные расходы', -interest),
    (9, 'Налог на прибыль', -income_tax), (10, 'Чистая прибыль', revenue - cogs - opex - depreciation - interest - income_tax)) x(line_no, line, value);

CREATE OR REPLACE VIEW v_bi_balance AS
SELECT month_end, account_type, report_line, line_order, balance FROM v_balance_month;

-- Cash Flow косвенным методом помесячно: изменения балансовых строк между концами месяцев
CREATE OR REPLACE VIEW v_bi_cashflow AS
WITH b AS (
    SELECT month_end, report_line,
           balance - COALESCE(LAG(balance) OVER (PARTITION BY report_line ORDER BY month_end), 0) AS delta
    FROM (SELECT month_end, report_line, SUM(balance) AS balance FROM v_balance_month GROUP BY 1, 2) s
), p AS (
    SELECT (month + INTERVAL '1 month - 1 day')::date AS month_end,
           revenue - cogs - opex - depreciation - interest - income_tax AS net_income, depreciation
    FROM v_pnl_month
)
SELECT p.month_end, 'Операционная' AS activity, 'Чистая прибыль' AS line, p.net_income AS value FROM p
UNION ALL SELECT p.month_end, 'Операционная', 'Амортизация', p.depreciation FROM p
UNION ALL SELECT month_end, 'Операционная', 'Изменение: ' || report_line, -delta FROM b
          WHERE report_line IN ('Дебиторская задолженность', 'Товарные запасы', 'Расходы будущих периодов')
UNION ALL SELECT month_end, 'Операционная', 'Изменение: ' || report_line, delta FROM b
          WHERE report_line IN ('Кредиторская задолженность', 'Задолженность по зарплате', 'Налог на прибыль к уплате');
-- Примечание: в первом месяце LAG пуст, поэтому январь 2024 содержит начальные остатки — в BI фильтруйте с 2024-02.

-- Проверка витрины P&L: EBITDA по годам
SELECT EXTRACT(YEAR FROM month)::int AS year, ROUND(SUM(value) / 1e6, 1) AS ebitda_mln
FROM v_bi_pnl WHERE line = 'EBITDA' GROUP BY 1 ORDER BY 1;
