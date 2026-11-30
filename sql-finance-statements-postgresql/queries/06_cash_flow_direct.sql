-- 06. Движение денег прямым методом: поступления и платежи по статьям + сверка с косвенным методом
-- Вопрос: из чего конкретно складываются поступления и выплаты?
-- Приёмы: самосоединение строк одной проводки (денежная строка × корреспондирующий счёт), CASE-классификация статей
SET search_path TO fin;
WITH cash AS (
    SELECT e.entry_id, e.entry_date, l.debit - l.credit AS cash_amount
    FROM journal_lines l JOIN journal_entries e ON e.entry_id = l.entry_id
    WHERE l.account_code = '1010' AND e.document_type <> 'Начальные остатки'
), corr AS (                                     -- корреспондирующий счёт денежной проводки
    SELECT c.entry_date, c.cash_amount, l.account_code AS corr_account
    FROM cash c JOIN journal_lines l ON l.entry_id = c.entry_id AND l.account_code <> '1010'
), cls AS (
    SELECT *, CASE corr_account
                  WHEN '1100' THEN '1. Поступления от покупателей'
                  WHEN '2100' THEN '2. Оплата поставщикам'
                  WHEN '2200' THEN '3. Выплата заработной платы'
                  WHEN '1300' THEN '4. Аренда'
                  WHEN '2300' THEN '6. Налог на прибыль'
                  WHEN '7100' THEN '7. Проценты по кредиту'
                  WHEN '1500' THEN '8. Капитальные вложения'
                  WHEN '2500' THEN '9. Кредит: получение и погашение'
                  WHEN '3100' THEN '10. Дивиденды'
                  ELSE '5. Прочие операционные платежи' END AS cash_item
    FROM corr
)
SELECT COALESCE(cash_item, 'ИТОГО изменение денег')                                        AS cash_item,
       ROUND(SUM(cash_amount) FILTER (WHERE EXTRACT(YEAR FROM entry_date) = 2024) / 1e6, 1) AS fy2024,
       ROUND(SUM(cash_amount) FILTER (WHERE EXTRACT(YEAR FROM entry_date) = 2025) / 1e6, 1) AS fy2025,
       ROUND(SUM(cash_amount) FILTER (WHERE EXTRACT(YEAR FROM entry_date) = 2026) / 1e6, 1) AS m9_2026
FROM cls
GROUP BY GROUPING SETS ((cash_item), ())
ORDER BY NULLIF(SPLIT_PART(cash_item, '.', 1), 'ИТОГО изменение денег')::int NULLS LAST;
-- Строки 1–7 в сумме дают операционный поток и совпадают с CFO косвенного метода (запрос 05)
