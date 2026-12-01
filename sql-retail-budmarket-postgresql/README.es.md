# Analítica de la cadena de hipermercados de bricolaje «BudMarket» en SQL (PostgreSQL)

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Proyecto de portafolio: respondo a las preguntas del propietario de una cadena de hipermercados de bricolaje con consultas SQL sobre la base de ventas de 2025–2026. Los mismos datos se usan en mi dashboard de Power BI «BudMarket».

**Stack:** PostgreSQL 16 · CTE · funciones de ventana · GROUPING SETS / ROLLUP · FILTER · PERCENTILE_CONT · vistas y vistas materializadas.

> Datos sintéticos: empresa ficticia, cifras generadas de forma verosímil para el mercado ucraniano, importes en grivnas.

## Datos

| Tabla | Filas | Contenido |
|---|---|---|
| `stores` | 14 | tiendas: formato, superficie, fecha de apertura, región |
| `categories` | 10 | categorías de productos |
| `sales_daily` | 85 250 | ingresos, coste, unidades, online por tienda × categoría × día |
| `traffic_daily` | 8 525 | tickets y visitantes por tienda × día |
| `sales_plan` | 281 | plan de ingresos por tienda × mes |
| `stock_month_end` | 2 940 | existencias a fin de mes |

```mermaid
erDiagram
    stores ||--o{ sales_daily : store_id
    categories ||--o{ sales_daily : category_id
    stores ||--o{ traffic_daily : store_id
    stores ||--o{ sales_plan : store_id
    stores ||--o{ stock_month_end : store_id
    categories ||--o{ stock_month_end : category_id
```

## Cómo ejecutarlo

```bash
createdb budmarket
psql -d budmarket -f sql/01_schema.sql
psql -d budmarket -f sql/02_load.sql      # ejecutar desde la raíz del repositorio
psql -d budmarket -f queries/01_kpi_by_year.sql
```

Los resultados de todas las consultas están en la carpeta [`results/`](results/).

## Consultas y conclusiones

### 00. Control de calidad de los datos antes del análisis

**Pregunta:** ¿están completos los datos, sin huecos ni anomalías?  
**Técnicas SQL:** UNION ALL, agregados, NOT EXISTS  
**Consulta:** [`queries/00_data_quality.sql`](queries/00_data_quality.sql)

| check_name | result |
|---|---|
| Más tickets que visitantes (días) | 0 |
| Filas de ventas | 85250 |
| Online mayor que los ingresos (filas) | 0 |
| Días de ventas sin tráfico | 0 |
| Periodo de ventas | 2025-01-01 — 2026-09-30 |
| Margen negativo (filas) | 0 |

### 01. Indicadores clave de la cadena por año (enero–septiembre, periodo comparable)

**Pregunta:** ¿cómo cambiaron los ingresos, el margen, los tickets y el ticket medio?  
**Técnicas SQL:** CTE, JOIN de dos agregados, ROUND, NULLIF  
**Consulta:** [`queries/01_kpi_by_year.sql`](queries/01_kpi_by_year.sql)

| year | revenue_bn_uah | gross_margin_pct | receipts | avg_check_uah | conversion_pct | online_share_pct |
|---|---|---|---|---|---|---|
| 2025 | 21.30 | 28.2 | 14545830 | 1464 | 64.5 | 13.0 |
| 2026 | 26.55 | 28.5 | 17591243 | 1509 | 64.6 | 17.9 |

> **Conclusión:** Los ingresos de 9 meses pasaron de 21,3 a 26,55 mil M de grivnas (+24,7 %) con un margen estable del 28,5 %. El crecimiento vino de los tickets (+21 %), no del ticket medio (+3 %). La cuota online subió del 13 % al 17,9 %.

### 02. Ranking de tiendas de 2026 y su peso en los ingresos de la cadena

**Pregunta:** ¿qué tiendas generan los ingresos y cuánto aportan?  
**Técnicas SQL:** funciones de ventana RANK y SUM() OVER (), cuota acumulada  
**Consulta:** [`queries/02_store_ranking.sql`](queries/02_store_ranking.sql)

| rnk | store_name | format | revenue_mln_uah | share_pct | cumulative_share_pct |
|---|---|---|---|---|---|
| 1 | Kyiv Pozniaky | Hipermercado XL | 3603.0 | 13.6 | 13.6 |
| 2 | Kyiv Obolón | Hipermercado XL | 3511.6 | 13.2 | 26.8 |
| 3 | Kyiv Teremky | Hipermercado XL | 2346.7 | 8.8 | 35.6 |
| 4 | Odesa | Hipermercado | 2225.6 | 8.4 | 44.0 |
| 5 | Dnipró | Hipermercado | 2083.7 | 7.8 | 51.9 |
| 6 | Leópolis | Hipermercado | 2067.0 | 7.8 | 59.6 |
| 7 | Vinnytsia | Hipermercado | 1803.7 | 6.8 | 66.4 |
| 8 | Járkov | Hipermercado | 1658.0 | 6.2 | 72.7 |

_…se muestran las primeras 8 filas de 14._

> **Conclusión:** Los tres hipermercados XL de Kyiv aportan el 35,6 % de los ingresos de la cadena, y las cinco primeras tiendas, más de la mitad.

### 03. Crecimiento de ingresos frente al año anterior por tienda y like-for-like

**Pregunta:** ¿quién crece más rápido que la cadena y cuál es el crecimiento sin las tiendas nuevas?  
**Técnicas SQL:** agregación condicional (FILTER), CASE, total con GROUPING SETS  
**Consulta:** [`queries/03_yoy_lfl.sql`](queries/03_yoy_lfl.sql)

| store | store_type | rev_2025_mln | rev_2026_mln | growth_pct |
|---|---|---|---|---|
| Rivne | Nuevo | 242.1 | 1139.8 | 370.8 |
| Odesa | Comparable (LFL) | 1775.1 | 2225.6 | 25.4 |
| Vinnytsia | Comparable (LFL) | 1438.6 | 1803.7 | 25.4 |
| Ivano-Frankivsk | Comparable (LFL) | 1059.9 | 1320.0 | 24.5 |
| Kyiv Obolón | Comparable (LFL) | 2896.0 | 3511.6 | 21.3 |
| Kyiv Pozniaky | Comparable (LFL) | 3007.9 | 3603.0 | 19.8 |
| Leópolis | Comparable (LFL) | 1801.7 | 2067.0 | 14.7 |
| Poltava | Comparable (LFL) | 1377.5 | 1576.4 | 14.4 |

_…se muestran las primeras 8 filas de 17._

> **Conclusión:** Crecimiento total del +24,7 %, comparable (LFL) del +16,2 %: cerca de un tercio del crecimiento de la cadena lo aportaron dos tiendas abiertas en 2025. Sin el corte LFL el crecimiento parecería mejor de lo que es.

### 04. Cumplimiento del plan de ingresos por tienda en 2026

**Pregunta:** ¿quién no cumple el plan y cuántos meses seguidos?  
**Técnicas SQL:** JOIN con un agregado mensual, DATE_TRUNC, CASE, COUNT FILTER  
**Consulta:** [`queries/04_plan_vs_fact.sql`](queries/04_plan_vs_fact.sql)

| store_name | completion_pct | months_below_plan | status |
|---|---|---|---|
| Kyiv Teremky | 95.4 | 8 | Ligero retraso |
| Odesa | 95.7 | 8 | Ligero retraso |
| Cherkasy | 96.4 | 8 | Ligero retraso |
| Zhytómyr | 96.4 | 6 | Ligero retraso |
| Vinnytsia | 96.7 | 6 | Ligero retraso |
| Kyiv Obolón | 96.9 | 6 | Ligero retraso |
| Járkov | 97.0 | 9 | Ligero retraso |
| Leópolis | 97.4 | 4 | Ligero retraso |

_…se muestran las primeras 8 filas de 14._

> **Conclusión:** Ninguna tienda cumplió el plan de 2026: cumplimiento del 95–99 %; las que más se quedan atrás son Kyiv Teremky y Odesa. Probablemente el plan está inflado un 2–4 %: tema para hablar con el director financiero.

### 05. Análisis ABC de categorías por beneficio bruto de 2026

**Pregunta:** ¿qué categorías generan el 80 % del beneficio y cuáles son la «cola»?  
**Técnicas SQL:** suma acumulada con ventana, CASE para las clases A/B/C  
**Consulta:** [`queries/05_category_abc.sql`](queries/05_category_abc.sql)

| category_name | revenue_mln | gross_profit_mln | margin_pct | cum_profit_share_pct | abc_class |
|---|---|---|---|---|---|
| Jardín y huerto | 3796 | 1321 | 34.8 | 17.4 | A |
| Materiales de construcción | 5459 | 978 | 17.9 | 30.3 | A |
| Materiales de acabado | 3219 | 896 | 27.8 | 42.2 | A |
| Herramienta | 2385 | 759 | 31.8 | 52.2 | A |
| Muebles | 2013 | 741 | 36.8 | 62.0 | A |
| Decoración y textil | 1696 | 725 | 42.8 | 71.5 | A |
| Iluminación y electricidad | 1762 | 597 | 33.9 | 79.4 | A |
| Fontanería | 1982 | 572 | 28.9 | 87.0 | B |

_…se muestran las primeras 8 filas de 10._

> **Conclusión:** «Jardín y huerto» lidera en beneficio bruto gracias a un margen del 35 %. Los materiales de construcción, con los mayores ingresos, dejan menos beneficio por su margen del 18 %. Los electrodomésticos (17 %) caen en la clase B.

### 06. Perfil semanal: ingresos medios diarios por día de la semana y formato (2026)

**Pregunta:** cuánto más fuertes son los fines de semana que los laborables: con esto planificamos los turnos de personal  
**Técnicas SQL:** EXTRACT(ISODOW), TO_CHAR, tabla dinámica con FILTER (pivot), índice sobre la media  
**Consulta:** [`queries/06_weekday_format.sql`](queries/06_weekday_format.sql)

| format | mon_idx | wed_idx | fri_idx | sat_idx | sun_idx | avg_day_revenue_mln |
|---|---|---|---|---|---|---|
| Hipermercado | 83 | 83 | 105 | 138 | 125 | 39.6 |
| Hipermercado XL | 83 | 83 | 105 | 137 | 124 | 34.7 |
| Tienda de barrio | 84 | 83 | 105 | 138 | 125 | 15.4 |

> **Conclusión:** El sábado supera en un 37–38 % al día medio; el lunes y el miércoles están un 17 % por debajo. El perfil es igual en todos los formatos, así que los turnos se pueden planificar con una sola plantilla.

### 07. Estacionalidad de las categorías: peso de cada mes en los ingresos anuales (2025, año completo)

**Pregunta:** cuándo es el pico de «Jardín y huerto» y de los materiales de construcción: con esto planificamos las compras  
**Técnicas SQL:** ventana con PARTITION BY, tabla dinámica de meses con FILTER  
**Consulta:** [`queries/07_seasonality.sql`](queries/07_seasonality.sql)

| category_name | jan | mar | apr | may | jul | nov | dec | peak_month |
|---|---|---|---|---|---|---|---|---|
| Jardín y huerto | 1.7 | 10.5 | 16.3 | 19.1 | 9.8 | 3.0 | 2.6 | 5 |
| Decoración y textil | 6.3 | 6.8 | 6.5 | 7.1 | 7.2 | 11.5 | 18.5 | 12 |
| Menaje y hogar | 7.1 | 7.5 | 7.1 | 7.7 | 7.7 | 10.1 | 14.5 | 12 |
| Electrodomésticos | 7.5 | 7.8 | 7.3 | 7.8 | 7.8 | 12.5 | 11.4 | 11 |
| Materiales de construcción | 4.3 | 7.5 | 9.5 | 10.9 | 10.3 | 8.6 | 5.7 | 5 |
| Iluminación y electricidad | 8.4 | 7.6 | 7.3 | 7.8 | 7.9 | 10.8 | 10.6 | 11 |
| Herramienta | 7.5 | 8.0 | 7.6 | 8.3 | 8.3 | 9.3 | 9.5 | 12 |
| Fontanería | 7.7 | 8.1 | 7.7 | 8.3 | 8.4 | 9.1 | 9.3 | 12 |

_…se muestran las primeras 8 filas de 10._

> **Conclusión:** Abril–mayo concentran el 35 % de los ingresos anuales de «Jardín y huerto»; en decoración, el 18,5 % de los ingresos llega en diciembre. Las compras de temporada deben hacerse con 2–3 meses de antelación.

### 08. Ingresos diarios de la cadena con media móvil de 7 días (septiembre de 2026)

**Pregunta:** ¿cuál es la tendencia sin el «ruido» de los fines de semana?  
**Técnicas SQL:** marco de ventana ROWS BETWEEN 6 PRECEDING AND CURRENT ROW, LAG  
**Consulta:** [`queries/08_moving_average.sql`](queries/08_moving_average.sql)

| sale_date | dow | revenue_mln | ma7_mln | wow_pct |
|---|---|---|---|---|
| 2026-09-01 | Tue | 83.7 | 99.6 | 2.3 |
| 2026-09-02 | Wed | 79.0 | 99.2 | -3.5 |
| 2026-09-03 | Thu | 81.8 | 99.0 | -2.0 |
| 2026-09-04 | Fri | 100.8 | 98.8 | -1.1 |
| 2026-09-05 | Sat | 131.8 | 97.8 | -5.0 |
| 2026-09-06 | Sun | 120.2 | 97.3 | -2.8 |
| 2026-09-07 | Mon | 82.7 | 97.2 | -1.3 |
| 2026-09-08 | Tue | 81.2 | 96.8 | -3.0 |

_…se muestran las primeras 8 filas de 30._

### 09. Mejor y peor mes de cada tienda en 2025

**Pregunta:** ¿cuánto difieren los ingresos entre el mes pico y el peor mes?  
**Técnicas SQL:** ROW_NUMBER en dos direcciones, agregación condicional  
**Consulta:** [`queries/09_best_worst_month.sql`](queries/09_best_worst_month.sql)

| store_name | best_month | best_mln | worst_month | worst_mln | peak_to_low_ratio |
|---|---|---|---|---|---|
| Rivne | 2025-12 | 103 | 2025-05 | 32 | 3.21 |
| Ivano-Frankivsk | 2025-05 | 143 | 2025-02 | 85 | 1.68 |
| Kyiv Obolón | 2025-05 | 389 | 2025-02 | 233 | 1.67 |
| Vinnytsia | 2025-05 | 195 | 2025-02 | 117 | 1.67 |
| Zhytómyr | 2025-05 | 118 | 2025-02 | 71 | 1.65 |
| Odesa | 2025-05 | 236 | 2025-02 | 144 | 1.64 |
| Kyiv Pozniaky | 2025-05 | 403 | 2025-02 | 249 | 1.61 |
| Cherkasy | 2025-05 | 154 | 2025-02 | 96 | 1.60 |

_…se muestran las primeras 8 filas de 14._

### 10. Rotación de existencias por categoría a finales de septiembre de 2026

**Pregunta:** ¿dónde está el dinero «congelado» en mercancía?  
**Técnicas SQL:** JOIN de la foto de existencias con el flujo de ventas, división por días, señal con CASE  
**Consulta:** [`queries/10_inventory_turnover.sql`](queries/10_inventory_turnover.sql)

| category_name | stock_mln | turnover_days | signal |
|---|---|---|---|
| Muebles | 328.5 | 69 | Normal |
| Electrodomésticos | 493.5 | 53 | Normal |
| Iluminación y electricidad | 192.8 | 44 | Normal |
| Menaje y hogar | 124.5 | 43 | Normal |
| Materiales de acabado | 375.4 | 42 | Normal |
| Herramienta | 257.0 | 41 | Normal |
| Fontanería | 220.5 | 41 | Normal |
| Jardín y huerto | 261.0 | 35 | Normal |

_…se muestran las primeras 8 filas de 10._

> **Conclusión:** Los muebles son los que más tardan en rotar (69 días) y acumulan 330 M de grivnas en existencias. Los materiales de construcción rotan más rápido; sus existencias equivalen a cerca de un mes de ventas.

### 11. Regiones y formatos: ingresos por m², margen y crecimiento con subtotales (ROLLUP)

**Pregunta:** ¿qué regiones aprovechan mejor la superficie?  
**Técnicas SQL:** agregado por tienda en una CTE y después GROUP BY ROLLUP y GROUPING()  
**Consulta:** [`queries/11_region_rollup.sql`](queries/11_region_rollup.sql)

| region | format | stores | rev_per_m2_ths_2026 | margin_pct_2026 | growth_pct |
|---|---|---|---|---|---|
| Este | Hipermercado | 2 | 69.3 | 27.7 | 9.3 |
| Este | — total región | 2 | 69.3 | 27.7 | 9.3 |
| Oeste | Tienda de barrio | 3 | 92.3 | 30.4 | 162.3 |
| Oeste | Hipermercado | 1 | 62.6 | 26.0 | 14.7 |
| Oeste | — total región | 4 | 78.3 | 28.7 | 76.6 |
| Kyiv | Hipermercado XL | 3 | 82.3 | 28.1 | 16.0 |
| Kyiv | — total región | 3 | 82.3 | 28.1 | 16.0 |
| Centro | Tienda de barrio | 2 | 102.8 | 29.1 | 13.4 |

_…se muestran las primeras 8 filas de 13._

> **Conclusión:** Las tiendas de barrio del Oeste generan 92 mil grivnas por m² frente a 63–72 mil de los hipermercados: el formato pequeño aprovecha mejor la superficie.

### 12. Llegada de las tiendas nuevas a ingresos «maduros»

**Pregunta:** ¿en cuántos meses alcanza una tienda nueva a las comparables en ingresos por m²?  
**Técnicas SQL:** AGE / meses desde la apertura, comparación con la media del formato mediante subconsulta  
**Consulta:** [`queries/12_new_store_rampup.sql`](queries/12_new_store_rampup.sql)

| store_name | month | months_open | rev_per_m2 | mature_avg_per_m2 | pct_of_mature |
|---|---|---|---|---|---|
| Rivne | 2025-05 | 0 | 2676 | 11343 | 24 |
| Rivne | 2025-06 | 1 | 4405 | 10385 | 42 |
| Rivne | 2025-07 | 2 | 4344 | 10005 | 43 |
| Rivne | 2025-08 | 3 | 4258 | 10148 | 42 |
| Rivne | 2025-09 | 4 | 4493 | 9330 | 48 |
| Rivne | 2025-10 | 5 | 5821 | 9248 | 63 |
| Rivne | 2025-11 | 6 | 7455 | 10078 | 74 |
| Rivne | 2025-12 | 7 | 8597 | 10089 | 85 |

_…se muestran las primeras 8 filas de 29._

> **Conclusión:** Jmelnytsky alcanzó el 100 % de los ingresos de las tiendas maduras en su 8.º mes: una referencia para el modelo financiero de nuevas aperturas.

### 13. Tiendas cuyo margen bruto cayó 3 meses seguidos (2026)

**Pregunta:** ¿dónde hay que revisar los descuentos y los precios de compra?  
**Técnicas SQL:** LAG de dos pasos, búsqueda de series  
**Consulta:** [`queries/13_margin_decline_streak.sql`](queries/13_margin_decline_streak.sql)

| store_name | streak_end_month | margin_start_pct | margin_end_pct | change_pp |
|---|---|---|---|---|
| Leópolis | 2026-03 | 27.1 | 25.9 | -1.16 |
| Jmelnytsky | 2026-03 | 31.6 | 30.5 | -1.10 |
| Zhytómyr | 2026-07 | 30.7 | 29.6 | -1.04 |
| Rivne | 2026-07 | 29.5 | 28.5 | -1.01 |
| Kyiv Teremky | 2026-08 | 28.1 | 27.1 | -1.01 |
| Poltava | 2026-08 | 28.5 | 27.5 | -1.00 |
| Rivne | 2026-08 | 29.5 | 28.5 | -0.99 |
| Ivano-Frankivsk | 2026-08 | 31.8 | 30.8 | -0.97 |

_…se muestran las primeras 8 filas de 17._

> **Conclusión:** Varias tiendas encadenan 3 meses de caída del margen: unos 1 p.p. por serie. Motivo para revisar promociones y precios de compra.

### 14. Tienda frente a la mediana de su formato: ingresos por m² y cuartil (2026)

**Pregunta:** ¿qué tiendas se quedan por detrás de la «norma» de su formato en rendimiento por superficie?  
**Técnicas SQL:** PERCENTILE_CONT (mediana), NTILE, JOIN con el agregado por formato  
**Consulta:** [`queries/14_store_vs_format_median.sql`](queries/14_store_vs_format_median.sql)

| store_name | format | rev_per_m2 | format_median | vs_median_pct | margin_pct | network_quartile |
|---|---|---|---|---|---|---|
| Kyiv Teremky | Hipermercado XL | 67049 | 85786 | -21.8 | 27.6 | 4 |
| Zhytómyr | Hipermercado | 59965 | 69270 | -13.4 | 30.1 | 4 |
| Leópolis | Hipermercado | 62637 | 69270 | -9.6 | 26.0 | 4 |
| Ivano-Frankivsk | Tienda de barrio | 94283 | 100063 | -5.8 | 31.5 | 1 |
| Járkov | Hipermercado | 69083 | 69270 | -0.3 | 29.9 | 3 |
| Kyiv Pozniaky | Hipermercado XL | 85786 | 85786 | 0.0 | 25.9 | 2 |
| Cherkasy | Tienda de barrio | 100063 | 100063 | 0.0 | 30.2 | 1 |
| Dnipró | Hipermercado | 69458 | 69270 | 0.3 | 25.9 | 3 |

_…se muestran las primeras 8 filas de 12._

> **Conclusión:** Kyiv Teremky está un 22 % por debajo de la mediana de su formato en ingresos por m²: principal candidata a una redistribución o a revisar el surtido.

### 15. Vistas para conectar Power BI (capa de data marts)

**Pregunta:** ¿cómo entregar a BI indicadores listos sin duplicar la lógica en DAX?  
**Técnicas SQL:** VIEW, MATERIALIZED VIEW, índice sobre la vista  
**Consulta:** [`queries/15_views_for_powerbi.sql`](queries/15_views_for_powerbi.sql)

| store_name | revenue_mln | receipts | avg_check | plan_pct |
|---|---|---|---|---|
| Kyiv Pozniaky | 394.9 | 209070 | 1889 | 100.6 |
| Kyiv Obolón | 386.4 | 202365 | 1910 | 104.0 |
| Kyiv Teremky | 245.6 | 130396 | 1883 | 94.1 |
| Odesa | 245.4 | 144321 | 1700 | 94.9 |
| Leópolis | 223.1 | 133155 | 1675 | 103.0 |

> **Conclusión:** Las vistas entregan a Power BI los indicadores mensuales de cada tienda ya calculados. La vista materializada por categorías se actualiza con un solo comando tras la carga.

## Estructura del repositorio

```
├── data/        archivos CSV con los datos
├── sql/         01_schema.sql — tablas y claves, 02_load.sql — carga
├── queries/     16 consultas analíticas (00 — control de calidad de los datos)
└── results/     resultados de las consultas en CSV
```
