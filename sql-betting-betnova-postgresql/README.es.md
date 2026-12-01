# BetNova: retención, LTV y segmentación de jugadores en SQL (PostgreSQL)

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Proyecto de portafolio: analítica de producto de una casa de apuestas con datos por jugador. Cohortes, retención, LTV frente al coste de captación, segmentación RFM, abandono, concentración de ingresos y detección de abuso de bonos.

**Stack:** PostgreSQL 16 · CTE · funciones de ventana (NTILE, LAG, ROW_NUMBER) · análisis de cohortes · gaps-and-islands · PERCENTILE_CONT · vistas.

> Datos sintéticos: muestra de 15 000 jugadores de la casa de apuestas ficticia BetNova, de enero de 2024 a septiembre de 2026, importes en grivnas.

## Términos

| Término | Valor |
|---|---|
| FTD | primer depósito del jugador (first time deposit) |
| GGR | apuestas menos pagos: ingreso bruto del juego |
| NGR | GGR menos bonos |
| Hold | GGR / volumen de apuestas, margen de la empresa |
| LTV | NGR acumulado por jugador en N meses de vida |
| CAC | gasto de marketing por cada nuevo depositante |

## Datos

| Tabla | Filas | Contenido |
|---|---|---|
| `players` | 15 000 | registro, fuente de captación, dispositivo, región, año de nacimiento |
| `bets_daily` | 175 962 | apuestas del jugador por día, deporte y tipo (live/prepartido) |
| `deposits` | 71 146 | recargas de saldo |
| `withdrawals` | 10 779 | retiradas |
| `bonuses` | 12 103 | bonos de bienvenida, cashback, bonos por depósito |
| `marketing_spend` | 99 | costes de captación por mes y canal |

Vistas auxiliares: `v_ftd` (primer depósito) y `v_player_month` (jugador × mes: volumen de apuestas, GGR, NGR, depósitos) — en [`sql/03_helper_views.sql`](sql/03_helper_views.sql).

```mermaid
erDiagram
    players ||--o{ bets_daily : player_id
    players ||--o{ deposits : player_id
    players ||--o{ withdrawals : player_id
    players ||--o{ bonuses : player_id
```

## Cómo ejecutarlo

```bash
createdb betnova
psql -d betnova -f sql/01_schema.sql
psql -d betnova -f sql/02_load.sql          # desde la raíz del repositorio
psql -d betnova -f sql/03_helper_views.sql
psql -d betnova -f queries/03_cohort_retention.sql
```

## Consultas y conclusiones

### 00. Control de calidad de los datos

**Pregunta:** ¿son coherentes las tablas entre sí?  
**Técnicas SQL:** UNION ALL, NOT EXISTS, comparación de fechas entre tablas  
**Consulta:** [`queries/00_data_quality.sql`](queries/00_data_quality.sql)

| check_name | result |
|---|---|
| Jugadores | 15000 |
| Periodo de apuestas | 2024-01-05 — 2026-09-30 |
| Apuestas anteriores al registro (filas) | 0 |
| Apuestas sin ningún depósito (jugadores) | 0 |
| Pago > 10 × apuesta (filas) | 0 |
| Hold medio, % | 6.16 |

> **Conclusión:** Los datos son coherentes: no hay apuestas anteriores al registro ni jugadores con apuestas sin depósito. El hold medio es del 6,2 %.

### 01. KPI mensuales: jugadores activos (MAU), nuevos depositantes, volumen, GGR, NGR (2026)

**Pregunta:** ¿cómo crecen la base y el dinero mes a mes?  
**Técnicas SQL:** JOIN de varios agregados por mes, LAG para el crecimiento  
**Consulta:** [`queries/01_monthly_kpi.sql`](queries/01_monthly_kpi.sql)

| month | mau | new_depositors | stake_mln | ggr_ths | ngr_ths | mau_mom_pct |
|---|---|---|---|---|---|---|
| 2026-01 | 1230 | 302 | 17.43 | 1026 | 797 |  |
| 2026-02 | 1168 | 256 | 16.60 | 988 | 770 | -5.0 |
| 2026-03 | 1206 | 314 | 17.58 | 1092 | 848 | 3.3 |
| 2026-04 | 1255 | 292 | 17.85 | 1103 | 860 | 4.1 |
| 2026-05 | 1285 | 320 | 17.75 | 969 | 711 | 2.4 |
| 2026-06 | 1269 | 280 | 18.44 | 1314 | 1087 | -1.2 |
| 2026-07 | 1341 | 357 | 19.03 | 1244 | 950 | 5.7 |
| 2026-08 | 1371 | 321 | 19.77 | 1194 | 927 | 2.2 |

_…se muestran las primeras 8 filas de 9._

> **Conclusión:** La base activa crece despacio en 2026 (1,2–1,35 mil jugadores al mes) y los bonos se comen cerca del 22 % del GGR.

### 02. Conversión de registro a primer depósito (FTD) y tiempo hasta él por fuente

**Pregunta:** ¿qué canal trae jugadores «vivos» y con qué rapidez pagan?  
**Técnicas SQL:** LEFT JOIN, COUNT/AVG con CASE, PERCENTILE_CONT para la mediana  
**Consulta:** [`queries/02_ftd_conversion.sql`](queries/02_ftd_conversion.sql)

| acquisition_source | registrations | depositors | conversion_pct | median_days_to_ftd | same_day_ftd_pct | avg_ftd_uah |
|---|---|---|---|---|---|---|
| Orgánico | 2339 | 1516 | 64.8 | 1 | 38.1 | 1347 |
| Buscadores/SEO | 3986 | 2320 | 58.2 | 1 | 35.1 | 1345 |
| Afiliados | 5698 | 2708 | 47.5 | 1 | 36.2 | 1389 |
| Publicidad display | 2977 | 1199 | 40.3 | 1 | 36.1 | 1239 |

> **Conclusión:** El tráfico orgánico convierte a depósito 1,6 veces mejor que la publicidad display (65 % frente a 40 %). Más de un tercio de los jugadores deposita el mismo día del registro.

### 03. Retención por cohortes: cuota de jugadores de la cohorte que apostaron en el mes N tras el FTD

**Pregunta:** ¿cuántos jugadores siguen activos a los 1, 3, 6 y 12 meses?  
**Técnicas SQL:** análisis de cohortes, diferencia de meses con AGE, tabla dinámica con FILTER  
**Consulta:** [`queries/03_cohort_retention.sql`](queries/03_cohort_retention.sql)

| cohort | cohort_size | m1 | m2 | m3 | m6 | m12 |
|---|---|---|---|---|---|---|
| 2024-01 | 72 | 77.8 | 56.9 | 43.1 | 19.4 | 9.7 |
| 2024-04 | 136 | 72.8 | 52.2 | 39.0 | 25.0 | 5.9 |
| 2024-07 | 167 | 74.9 | 55.7 | 40.7 | 24.0 | 4.2 |
| 2024-10 | 220 | 69.1 | 48.2 | 38.2 | 27.3 | 5.5 |
| 2025-01 | 240 | 77.1 | 55.0 | 45.4 | 24.6 | 5.8 |
| 2025-04 | 234 | 76.1 | 55.1 | 40.6 | 20.1 | 8.1 |
| 2025-07 | 245 | 69.4 | 53.9 | 40.8 | 22.9 | 6.5 |

> **Conclusión:** Al mes sigue activo entre el 70 y el 78 % de los depositantes, a los 3 meses cerca del 40 % y al año entre el 4 y el 10 %. La retención es estable entre cohortes, pero los tres primeros meses son críticos.

### 04. LTV por fuente: NGR acumulado por jugador a 3, 6 y 12 meses de vida

**Pregunta:** ¿cuánto dinero aporta un jugador de cada canal?  
**Técnicas SQL:** CTE, acumulación con suma condicional, solo cohortes «maduras»  
**Consulta:** [`queries/04_cohort_ltv.sql`](queries/04_cohort_ltv.sql)

| acquisition_source | ltv_3m | ltv_6m | ltv_12m |
|---|---|---|---|
| Orgánico | 1532 | 2532 | 3805 |
| Buscadores/SEO | 1243 | 1850 | 2459 |
| Afiliados | 1280 | 1749 | 2088 |
| Publicidad display | 791 | 1336 | 1749 |

> **Conclusión:** Un jugador orgánico aporta 3,8 mil grivnas de NGR en 12 meses, casi el doble que uno de afiliados (2,1 mil) o de publicidad display (1,7 mil).

### 05. Coste de captación (CAC) frente a LTV a 12 meses por canal

**Pregunta:** ¿qué canales se amortizan y cuáles queman presupuesto?  
**Técnicas SQL:** unión de tres agregados, ratio LTV/CAC, evaluación con CASE  
**Consulta:** [`queries/05_cac_payback.sql`](queries/05_cac_payback.sql)

| acquisition_source | ftd | cac_uah | ltv_12m_uah | ltv_to_cac | verdict |
|---|---|---|---|---|---|
| Orgánico | 757 | 0 | 3805 |  | Canal gratuito |
| Buscadores/SEO | 1186 | 1816 | 2459 | 1.35 | Se amortiza |
| Afiliados | 1363 | 2586 | 2088 | 0.81 | No se amortiza en un año |
| Publicidad display | 620 | 3763 | 1749 | 0.46 | No se amortiza en un año |

> **Conclusión:** En un año solo se amortizan los buscadores/SEO (LTV/CAC = 1,35). Los afiliados (0,81) y el display (0,46) no se amortizan en un año: conviene revisar las comisiones de afiliados y el presupuesto de display.

### 06. Segmentación RFM de depositantes a 30.09.2026

**Pregunta:** ¿a quién retener, a quién recuperar y a quién cuidar como VIP?  
**Técnicas SQL:** NTILE(5) sobre tres métricas, CASE para los segmentos, funciones de ventana  
**Consulta:** [`queries/06_rfm_segments.sql`](queries/06_rfm_segments.sql)

| segment | players | players_pct | avg_recency_days | avg_deposits_cnt | deposits_mln | deposits_share_pct |
|---|---|---|---|---|---|---|
| 1. VIP / Campeones | 1008 | 13.0 | 58 | 20.1 | 52.27 | 38.9 |
| 2. Fieles | 958 | 12.4 | 64 | 8.3 | 7.87 | 5.9 |
| 3. Nuevos / recientes | 1130 | 14.6 | 65 | 2.8 | 3.43 | 2.6 |
| 4. Adormecidos | 1549 | 20.0 | 278 | 10.0 | 28.59 | 21.3 |
| 5. Valiosos perdidos — recuperar | 1129 | 14.6 | 578 | 13.3 | 37.16 | 27.7 |
| 6. Perdidos | 1969 | 25.4 | 617 | 4.6 | 5.05 | 3.8 |

> **Conclusión:** El 13 % de los depositantes (VIP) aporta el 39 % de todos los depósitos. Un segmento aparte con mucho dinero son los «valiosos perdidos»: 1,1 mil jugadores y el 28 % de los depósitos históricos. Son el objetivo principal de las campañas de reactivación.

### 07. Abandono mensual: cuota de jugadores activos el mes anterior que no lo están en el actual

**Pregunta:** ¿crece el abandono y en qué canal es mayor?  
**Técnicas SQL:** autounión por mes con INTERVAL, cuotas condicionales  
**Consulta:** [`queries/07_monthly_churn.sql`](queries/07_monthly_churn.sql)

| month | active_prev_month | churn_pct | churn_affiliate_pct | churn_organic_pct |
|---|---|---|---|---|
| 2026-01 | 1190 | 24.9 | 31.1 | 15.9 |
| 2026-02 | 1230 | 28.6 | 35.7 | 20.1 |
| 2026-03 | 1168 | 27.7 | 33.6 | 18.9 |
| 2026-04 | 1206 | 23.0 | 30.4 | 15.6 |
| 2026-05 | 1255 | 25.4 | 29.2 | 22.8 |
| 2026-06 | 1285 | 26.7 | 32.3 | 18.2 |
| 2026-07 | 1269 | 26.2 | 30.4 | 23.3 |
| 2026-08 | 1341 | 25.1 | 31.4 | 18.5 |

_…se muestran las primeras 8 filas de 9._

> **Conclusión:** El abandono mensual se mantiene en el 23–29 %. En los jugadores de afiliados es casi el doble que en los orgánicos.

### 08. Concentración de ingresos: qué parte del GGR aportan el top 1 % y el top 10 % de jugadores (2026)

**Pregunta:** ¿cuánto depende el negocio de los jugadores VIP?  
**Técnicas SQL:** NTILE(100), cuotas acumuladas, total con GROUPING SETS  
**Consulta:** [`queries/08_pareto_top_players.sql`](queries/08_pareto_top_players.sql)

| player_group | players | ggr_ths | ggr_share_pct | winners_pct |
|---|---|---|---|---|
| 1. Top 1 % | 39 | 2232 | 21.8 | 0.0 |
| 2. Top 2–10 % | 351 | 5481 | 53.5 | 0.0 |
| 3. 11–50% | 1524 | 3550 | 34.7 | 0.0 |
| 4. Resto 50 % | 1900 | -1021 | -10.0 | 55.3 |

> **Conclusión:** El top 10 % de los jugadores aporta el 75 % del GGR, mientras que el 50 % inferior deja en conjunto un resultado negativo para la empresa: más de la mitad de ellos gana dinero.

### 09. Deporte favorito del jugador y margen de la empresa por deporte

**Pregunta:** ¿en qué apuestan los jugadores y dónde gana más la empresa?  
**Técnicas SQL:** ROW_NUMBER para elegir la moda, JOIN de agregados  
**Consulta:** [`queries/09_favorite_sport.sql`](queries/09_favorite_sport.sql)

| sport | players_favorite | players_pct | stake_mln | hold_pct | hold_live_pct |
|---|---|---|---|---|---|
| Fútbol | 3926 | 50.7 | 193.4 | 6.33 | 5.36 |
| Tenis | 1079 | 13.9 | 56.7 | 6.06 | 5.04 |
| Baloncesto | 943 | 12.2 | 47.5 | 5.56 | 4.49 |
| eSports | 939 | 12.1 | 48.1 | 7.14 | 6.24 |
| Hockey | 449 | 5.8 | 25.7 | 5.43 | 4.31 |
| Tenis de mesa | 407 | 5.3 | 24.9 | 5.11 | 6.61 |

> **Conclusión:** La mitad de los jugadores apuesta al fútbol. Los eSports dan el mejor margen (7,1 %). El live tiene menos margen que el prepartido en todos los deportes salvo el tenis de mesa.

### 10. Sospecha de abuso de bonos: muchos bonos, poco juego, retiradas superiores a los depósitos

**Pregunta:** ¿a quién enviar a revisión del departamento de seguridad?  
**Técnicas SQL:** varias CTE con agregados, HAVING, puntuación de riesgo compuesta  
**Consulta:** [`queries/10_bonus_abuse.sql`](queries/10_bonus_abuse.sql)

| risk_score | players | bonuses_ths | avg_bonus_to_deposit_pct | net_outflow_ths |
|---|---|---|---|---|
| 4 | 22 | 274 | 496 | 143 |
| 3 | 75 | 531 | 363 | 360 |
| 2 | 305 | 714 | 124 | 1007 |
| 1 | 2278 | 1314 | 22 | 997 |

> **Conclusión:** 97 jugadores con puntuación 3–4 recibieron 0,8 M de grivnas en bonos, con una ratio media bono/depósito del 360–500 %. La lista pasa a revisión manual.

### 11. Intervalos entre depósitos y depósito medio por canal de registro

**Pregunta:** ¿con qué frecuencia recargan los jugadores y varía según el dispositivo?  
**Técnicas SQL:** LAG por jugador, resta de fechas, mediana con PERCENTILE_CONT  
**Consulta:** [`queries/11_deposit_intervals.sql`](queries/11_deposit_intervals.sql)

| reg_channel | depositors | deposits_per_player | median_days_between | avg_deposit_uah | repeat_within_7d_pct |
|---|---|---|---|---|---|
| mobile_web | 1943 | 9.4 | 8 | 1816 | 48.6 |
| app | 4770 | 9.2 | 8 | 1819 | 48.2 |
| desktop | 1030 | 9.0 | 8 | 2361 | 49.0 |

> **Conclusión:** La frecuencia de recarga es igual en todos los dispositivos (mediana de 8 días), pero los jugadores de escritorio depositan un 30 % más.

### 12. Reactivación: jugadores que volvieron tras una pausa de 60+ días (problema de «huecos e islas»)

**Pregunta:** ¿cuántos jugadores «dormidos» vuelven por sí solos y cuánto aportan?  
**Técnicas SQL:** LAG sobre fechas de actividad, marcado de sesiones, gaps-and-islands  
**Consulta:** [`queries/12_reactivation_gaps.sql`](queries/12_reactivation_gaps.sql)

| pause_length | returns | players | avg_ggr_90d_after_uah | total_ggr_ths |
|---|---|---|---|---|
| 60–119 días | 364 | 364 | 2215 | 806 |
| 120+ días | 486 | 486 | 1554 | 755 |

> **Conclusión:** 850 regresos tras una pausa de 60+ días aportaron 1,6 M de grivnas de GGR en los 90 días posteriores. Cuanto más corta la pausa, más valioso es el jugador que vuelve.

### 13. Cuota de apuestas en live por trimestre y peso del live en el GGR

**Pregunta:** ¿se desplazan los jugadores hacia el live y qué significa para el margen?  
**Técnicas SQL:** DATE_TRUNC('quarter'), cuotas con FILTER, LAG para el cambio  
**Consulta:** [`queries/13_live_share_trend.sql`](queries/13_live_share_trend.sql)

| quarter | live_stake_share_pct | live_ggr_share_pct | hold_pct | live_share_change_pp |
|---|---|---|---|---|
| 2024-Q1 | 52.2 | 52.8 | 5.51 |  |
| 2024-Q2 | 55.6 | 65.5 | 5.95 | 3.4 |
| 2024-Q3 | 54.8 | 47.1 | 6.56 | -0.8 |
| 2024-Q4 | 55.0 | 44.3 | 6.78 | 0.3 |
| 2025-Q1 | 55.9 | 44.6 | 5.22 | 0.9 |
| 2025-Q2 | 53.7 | 48.6 | 6.31 | -2.3 |
| 2025-Q3 | 54.7 | 42.6 | 5.08 | 1.1 |
| 2025-Q4 | 55.6 | 49.9 | 7.02 | 0.9 |

_…se muestran las primeras 8 filas de 11._

> **Conclusión:** La cuota del live es estable (54–56 % del volumen), mientras que su peso en el GGR fluctúa más por su menor margen y la volatilidad de los resultados.

### 14. Vista «perfil del jugador» para Power BI / CRM

**Pregunta:** ¿cómo entregar a marketing una sola tabla con todo lo importante del jugador?  
**Técnicas SQL:** CREATE VIEW, varios LEFT JOIN a agregados, COALESCE, estado calculado  
**Consulta:** [`queries/14_view_player_profile.sql`](queries/14_view_player_profile.sql)

| status | players | avg_age | ngr_ths |
|---|---|---|---|
| Sin depósito | 7257 | 40 | 0 |
| Perdido | 5701 | 41 | 12278 |
| Activo | 1442 | 41 | 4493 |
| Adormecido | 600 | 40 | 1603 |

> **Conclusión:** La vista del perfil del jugador une registro, FTD, actividad, depósitos y NGR, y asigna un estado. Es una tabla lista para el CRM y Power BI.

## Estructura del repositorio

```
├── data/        archivos CSV
├── sql/         esquema, carga, vistas auxiliares
├── queries/     15 consultas (00 — control de calidad de los datos)
└── results/     resultados en CSV
```
