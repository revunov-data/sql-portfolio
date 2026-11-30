-- 09. Лучший и худший месяц каждого магазина в 2025 году
-- Вопрос: насколько отличается выручка в пиковый и провальный месяц?
-- Приёмы: ROW_NUMBER в двух направлениях, условная агрегация
SET search_path TO retail;
WITH m AS (
    SELECT store_id, DATE_TRUNC('month', sale_date)::date AS month, SUM(revenue) AS revenue
    FROM sales_daily
    WHERE sale_date BETWEEN '2025-01-01' AND '2025-12-31'
    GROUP BY 1, 2
), r AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY store_id ORDER BY revenue DESC) AS rn_best,
              ROW_NUMBER() OVER (PARTITION BY store_id ORDER BY revenue ASC)  AS rn_worst
    FROM m
)
SELECT st.store_name,
       TO_CHAR(MAX(month) FILTER (WHERE rn_best = 1), 'YYYY-MM')  AS best_month,
       ROUND(MAX(revenue) FILTER (WHERE rn_best = 1) / 1e6)       AS best_mln,
       TO_CHAR(MAX(month) FILTER (WHERE rn_worst = 1), 'YYYY-MM') AS worst_month,
       ROUND(MAX(revenue) FILTER (WHERE rn_worst = 1) / 1e6)      AS worst_mln,
       ROUND(MAX(revenue) FILTER (WHERE rn_best = 1) / MAX(revenue) FILTER (WHERE rn_worst = 1), 2) AS peak_to_low_ratio
FROM r JOIN stores st USING (store_id)
GROUP BY st.store_name
ORDER BY peak_to_low_ratio DESC;
