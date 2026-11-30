-- 06. RFM-сегментация депозиторов на 30.09.2026
-- Вопрос: кого удерживать, кого возвращать, кого беречь как VIP?
-- R — дней с последнего депозита, F — число депозитов, M — сумма депозитов за всё время
-- Приёмы: NTILE(5) по трём метрикам, CASE для сегментов, оконные функции
SET search_path TO betting;
WITH base AS (
    SELECT player_id,
           DATE '2026-09-30' - MAX(deposit_date)                                        AS recency_days,
           COUNT(*)                                                                    AS frequency,
           SUM(amount)                                                                 AS monetary
    FROM deposits GROUP BY player_id
), scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC) AS r,
           NTILE(5) OVER (ORDER BY frequency)        AS f,
           NTILE(5) OVER (ORDER BY monetary)         AS m
    FROM base
), seg AS (
    SELECT *,
           CASE WHEN r >= 4 AND f >= 4 AND m >= 4 THEN '1. VIP / Чемпионы'
                WHEN r >= 4 AND f >= 3            THEN '2. Лояльные'
                WHEN r >= 4                       THEN '3. Новые / недавние'
                WHEN r = 3                        THEN '4. Засыпающие'
                WHEN r <= 2 AND m >= 4            THEN '5. Ушедшие ценные — вернуть'
                ELSE '6. Ушедшие' END AS segment
    FROM scored
)
SELECT segment, COUNT(*) AS players,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)                  AS players_pct,
       ROUND(AVG(recency_days))                                           AS avg_recency_days,
       ROUND(AVG(frequency), 1)                                           AS avg_deposits_cnt,
       ROUND(SUM(monetary) / 1e6, 2)                                      AS deposits_mln,
       ROUND(100 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1)         AS deposits_share_pct
FROM seg
GROUP BY segment
ORDER BY segment;
