-- 02. Воронка сайта: сессии → просмотр товара → корзина → оформление → заказ (2026)
-- Вопрос: на каком шаге и на каком устройстве теряем покупателей?
-- Приёмы: агрегаты по шагам, конверсии между шагами, WITH ROLLUP для итога
USE pokupai;
SELECT COALESCE(device, 'ВСЕ УСТРОЙСТВА')                         AS device,
       SUM(sessions)                                             AS sessions,
       ROUND(100 * SUM(product_views) / SUM(sessions), 1)        AS view_rate_pct,
       ROUND(100 * SUM(add_to_cart)   / SUM(product_views), 1)   AS cart_rate_pct,
       ROUND(100 * SUM(checkouts)     / SUM(add_to_cart), 1)     AS checkout_rate_pct,
       ROUND(100 * SUM(orders)        / SUM(checkouts), 1)       AS purchase_rate_pct,
       ROUND(100 * SUM(orders)        / SUM(sessions), 2)        AS conversion_pct
FROM funnel_daily
WHERE event_date >= '2026-01-01'
GROUP BY device WITH ROLLUP;
