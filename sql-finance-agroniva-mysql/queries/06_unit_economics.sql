-- 06. Юнит-экономика культур: себестоимость тонны и гектара против цены реализации, урожайность безубыточности
-- Вопрос: какие культуры выгодно сеять при нынешних ценах и сколько надо собрать, чтобы выйти в ноль?
-- Приёмы: JOIN урожая с продажами сезона, средневзвешенная цена, вычисление точки безубыточности
USE agroniva_fin;
WITH price AS (                                  -- средняя цена реализации урожая года Y (продажи с июля Y по июнь Y+1)
    SELECT crop,
           YEAR(month) - (MONTH(month) < 7)          AS harvest_year,
           SUM(revenue_uah) / SUM(volume_t)          AS price_uah_t,
           SUM(volume_t * price_usd) / SUM(volume_t) AS price_usd_t
    FROM sales_contracts
    GROUP BY crop, harvest_year
)
SELECT h.crop, h.harvest_year,
       ROUND(h.gross_t / h.area_ha, 2)                          AS yield_t_ha,
       ROUND(h.field_costs_uah / h.area_ha)                     AS cost_per_ha,
       ROUND(h.field_costs_uah / h.gross_t)                     AS cost_per_t,
       ROUND(p.price_uah_t)                                     AS price_uah_t,
       ROUND(p.price_usd_t)                                     AS price_usd_t,
       ROUND(p.price_uah_t - h.field_costs_uah / h.gross_t)     AS margin_per_t,
       ROUND(h.field_costs_uah / h.area_ha / p.price_uah_t, 2)  AS breakeven_yield_t_ha
FROM harvest_results h
JOIN price p ON p.crop = h.crop AND p.harvest_year = h.harvest_year
WHERE h.gross_t > 0 AND h.harvest_year IN (2024, 2025)
ORDER BY h.harvest_year, margin_per_t DESC;
