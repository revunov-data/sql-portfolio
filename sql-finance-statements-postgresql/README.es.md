# TechnoDistribución: los tres estados financieros a partir de asientos en SQL (PostgreSQL)

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Proyecto de portafolio: monto la cuenta de pérdidas y ganancias, el balance y el estado de flujos de efectivo (por los métodos indirecto y directo) a partir del libro de asientos, como en un sistema contable real. Los informes se concilian entre sí: el balance cuadra cada mes y la variación de caja del flujo de efectivo coincide con el saldo de la cuenta.

**Stack:** PostgreSQL 16 · partida doble · plan de cuentas con mapeo a líneas de informe · CTE · FILTER · GROUPING SETS · LATERAL (VALUES) para pivotar · funciones de ventana (LTM) · vistas.

> Datos sintéticos: distribuidor mayorista de electrónica (ficticio), enero de 2024 a septiembre de 2026, importes en grivnas. Tipo del impuesto sobre beneficios: 18 %.

## Cómo funciona el modelo

```mermaid
flowchart LR
    COA[chart_of_accounts<br/>plan de cuentas + mapeo] --> V[v_account_month<br/>movimientos por cuenta]
    JE[journal_entries] --> V
    JL[journal_lines<br/>debe / haber] --> V
    V --> PL[v_pnl_month<br/>P&L]
    V --> BS[v_balance_month<br/>balance]
    PL --> BS
    JL --> CF[Cash Flow<br/>indirecto y directo]
    BUD[budget_pnl] --> PF[presupuesto vs real]
    PL --> PF
```

- **El plan de cuentas** (22 cuentas) incluye el mapeo: a qué estado (`BS` / `PL`) y a qué línea va cada cuenta.
- **El libro** tiene 529 asientos y 1 068 líneas. Saldos iniciales, ventas, compras, nóminas (devengo y pago), alquiler mediante gastos anticipados, amortización, préstamo e intereses, impuestos y dividendos.
- **El balance** son los saldos acumulados de las cuentas de balance. Resultados acumulados = cuenta 3100 + resultado acumulado de la cuenta de resultados (las cuentas de ingresos y gastos no se cierran, como en la contabilidad de gestión).
- **Flujo de efectivo por el método indirecto:** beneficio neto ajustado por partidas no monetarias y variación del capital circulante. **Por el método directo:** asientos de caja clasificados según la cuenta de contrapartida.

## Cómo ejecutarlo

```bash
createdb technodistr
psql -d technodistr -f sql/01_schema.sql
psql -d technodistr -f sql/02_load.sql        # desde la raíz del repositorio
psql -d technodistr -f sql/03_core_views.sql
psql -d technodistr -f queries/05_cash_flow_indirect.sql
```

## Informes y conclusiones

Importes en millones de grivnas.

### 00. Control de la integridad contable

**Pregunta:** ¿cuadran los asientos y se cumple la ecuación del balance cada mes?  
**Técnicas SQL:** HAVING para encontrar asientos descuadrados, comprobación de «Activo = Pasivo + Patrimonio» en todos los meses  
**Consulta:** [`queries/00_integrity_checks.sql`](queries/00_integrity_checks.sql)

| check_name | result |
|---|---|
| Asientos descuadrados | 0 |
| Saldo del balance de comprobación (debe − haber) | 0.00 |
| Meses en que Activo ≠ Pasivo + Patrimonio | 0 |
| Asientos en el libro | 529 |

> **Conclusión:** Los 529 asientos cuadran y la ecuación «Activo = Pasivo + Patrimonio» se cumple al cierre de cada uno de los 33 meses.

### 01. Balance de sumas y saldos de enero–septiembre de 2026

**Pregunta:** ¿qué saldos y movimientos tiene cada cuenta en el periodo?  
**Técnicas SQL:** agregación condicional por fechas (FILTER), saldo con el signo «natural» de la cuenta, fila de total con GROUPING SETS  
**Consulta:** [`queries/01_trial_balance.sql`](queries/01_trial_balance.sql)

| account | account_name | open_debit_mln | open_credit_mln | turnover_debit_mln | turnover_credit_mln | close_debit_mln | close_credit_mln |
|---|---|---|---|---|---|---|---|
| 1010 | Efectivo | 44.22 | 0.00 | 924.37 | 923.35 | 45.24 | 0.00 |
| 1100 | Clientes (cuentas a cobrar) | 99.24 | 0.00 | 924.35 | 924.37 | 99.23 | 0.00 |
| 1200 | Existencias de mercancías | 124.07 | 0.00 | 690.79 | 691.58 | 123.27 | 0.00 |
| 1300 | Gastos anticipados | 2.40 | 0.00 | 25.19 | 25.19 | 2.40 | 0.00 |
| 1500 | Inmovilizado material (coste) | 96.81 | 0.00 | 9.79 | 0.00 | 106.60 | 0.00 |
| 1590 | Amortización acumulada | 0.00 | 40.72 | 0.00 | 9.51 | 0.00 | 50.23 |
| 2100 | Proveedores (cuentas a pagar) | 0.00 | 89.12 | 706.20 | 690.79 | 0.00 | 73.71 |
| 2200 | Nóminas a pagar | 0.00 | 6.66 | 60.73 | 61.36 | 0.00 | 7.30 |
| 2300 | Impuesto sobre beneficios a pagar | 0.00 | 4.91 | 14.25 | 13.14 | 0.00 | 3.80 |
| 2500 | Préstamo bancario | 0.00 | 49.00 | 13.50 | 0.00 | 0.00 | 35.50 |
| 3000 | Capital social | 0.00 | 25.00 | 0.00 | 0.00 | 0.00 | 25.00 |
| 3100 | Resultados de ejercicios anteriores | 0.00 | 32.80 | 30.00 | 0.00 | 0.00 | 2.80 |
| 4000 | Ingresos por ventas | 0.00 | 2157.99 | 0.00 | 924.35 | 0.00 | 3082.35 |
| 5000 | Coste de las mercancías vendidas | 1637.70 | 0.00 | 691.58 | 0.00 | 2329.29 | 0.00 |
| 6100 | Sueldos y cargas sociales | 143.55 | 0.00 | 61.36 | 0.00 | 204.91 | 0.00 |
| 6200 | Alquiler de almacén y oficina | 59.90 | 0.00 | 25.19 | 0.00 | 85.10 | 0.00 |
| 6300 | Marketing | 39.09 | 0.00 | 17.02 | 0.00 | 56.11 | 0.00 |
| 6400 | Logística y entrega | 66.98 | 0.00 | 28.91 | 0.00 | 95.90 | 0.00 |
| 6500 | Otros gastos operativos | 30.48 | 0.00 | 12.60 | 0.00 | 43.08 | 0.00 |
| 6600 | Amortización | 19.72 | 0.00 | 9.51 | 0.00 | 29.23 | 0.00 |
| 7100 | Gastos financieros | 16.01 | 0.00 | 5.16 | 0.00 | 21.17 | 0.00 |
| 8000 | Impuesto sobre beneficios | 26.02 | 0.00 | 13.14 | 0.00 | 39.16 | 0.00 |
| TOTAL | Capital social | 2406.20 | 2406.20 | 4263.65 | 4263.65 | 3280.68 | 3280.68 |

> **Conclusión:** Los totales deudores y acreedores del balance de sumas y saldos son iguales por pares. Es la primera comprobación estándar antes de montar los estados.

### 02. Cuenta de pérdidas y ganancias: 2024, 2025, 9 meses de 2025 y 9 meses de 2026

**Pregunta:** ¿cómo evolucionaron los ingresos, el margen, el EBITDA y el beneficio neto?  
**Técnicas SQL:** agregados por periodo, columnas a filas con CROSS JOIN LATERAL (VALUES ...)  
**Consulta:** [`queries/02_pnl_annual.sql`](queries/02_pnl_annual.sql)

| line | fy2024 | fy2025 | m9_2025 | m9_2026 | change_pct |
|---|---|---|---|---|---|
| Ingresos | 997.9 | 1160.1 | 785.4 | 924.4 | 17.7 |
| Coste de ventas | -754.7 | -883.0 | -598.7 | -691.6 | 15.5 |
| Beneficio bruto | 243.2 | 277.1 | 186.7 | 232.8 | 24.7 |
| Gastos operativos | -158.8 | -181.2 | -130.9 | -145.1 | 10.8 |
| EBITDA | 84.4 | 95.9 | 55.8 | 87.7 | 57.2 |
| Amortización | -8.7 | -11.0 | -8.0 | -9.5 | 19.5 |
| Resultado de explotación (EBIT) | 75.7 | 84.9 | 47.8 | 78.2 | 63.5 |
| Gastos financieros | -8.3 | -7.7 | -5.7 | -5.2 | -8.7 |
| Beneficio antes de impuestos | 67.4 | 77.1 | 42.2 | 73.0 | 73.2 |
| Impuesto sobre beneficios | -12.1 | -13.9 | -7.6 | -13.1 | 73.2 |
| Beneficio neto | 55.3 | 63.3 | 34.6 | 59.9 | 73.2 |
| Margen bruto, % | 24.4 | 23.9 | 23.8 | 25.2 |  |
| Margen EBITDA, % | 8.5 | 8.3 | 7.1 | 9.5 |  |
| Margen neto, % | 5.5 | 5.5 | 4.4 | 6.5 |  |

> **Conclusión:** En los 9 meses de 2026 los ingresos crecieron un 17,7 % y el EBITDA un 57 %. El crecimiento vino de la recuperación del margen bruto (23,8 % → 25,2 %) con gastos creciendo más despacio (+10,8 %). Margen neto del 6,5 % frente al 4,4 %.

### 03. Presupuesto vs real de la cuenta de resultados por meses de 2026 y acumulado

**Pregunta:** ¿dónde va la empresa por detrás del presupuesto: en ingresos o en gastos?  
**Técnicas SQL:** JOIN de real con presupuesto, total acumulado SUM() OVER (ORDER BY ...)  
**Consulta:** [`queries/03_budget_vs_actual.sql`](queries/03_budget_vs_actual.sql)

| month | revenue_mln | budget_revenue_mln | revenue_var_pct | ebitda_mln | budget_ebitda_mln | ebitda_ytd_mln | ebitda_ytd_var_pct |
|---|---|---|---|---|---|---|---|
| 2026-01 | 78.6 | 87.4 | -10.0 | 4.7 | 6.6 | 4.7 | -29.7 |
| 2026-02 | 84.7 | 93.0 | -9.0 | 5.8 | 7.7 | 10.4 | -27.4 |
| 2026-03 | 102.2 | 106.6 | -4.1 | 10.0 | 10.3 | 20.5 | -17.1 |
| 2026-04 | 110.7 | 111.5 | -0.7 | 12.4 | 11.3 | 32.8 | -8.6 |
| 2026-05 | 101.8 | 113.2 | -10.1 | 9.9 | 11.5 | 42.7 | -10.0 |
| 2026-06 | 106.9 | 115.0 | -7.0 | 9.8 | 11.8 | 52.6 | -11.3 |
| 2026-07 | 106.5 | 116.7 | -8.8 | 10.8 | 12.1 | 63.4 | -11.2 |
| 2026-08 | 111.7 | 120.9 | -7.6 | 10.7 | 12.9 | 74.1 | -12.1 |
| 2026-09 | 121.2 | 130.0 | -6.7 | 13.6 | 14.6 | 87.7 | -11.3 |

> **Conclusión:** Los ingresos están un 4–10 % por debajo del presupuesto cada mes y el EBITDA acumulado a septiembre, un 11 % por debajo del plan. El desfase lo explican los ingresos, no los gastos: el presupuesto preveía un crecimiento del +20 % anual y el real ronda el 17 %.

### 04. Balance a 31.12.2024, 31.12.2025 y 30.09.2026

**Pregunta:** ¿cómo cambiaron los activos, la deuda y el patrimonio? ¿Cuadra el balance?  
**Técnicas SQL:** tabla dinámica por fechas con FILTER, secciones y totales con GROUPING SETS, fila de control, orden según las líneas del informe  
**Consulta:** [`queries/04_balance_sheet.sql`](queries/04_balance_sheet.sql)

| section | line | at_2024_12_31 | at_2025_12_31 | at_2026_09_30 |
|---|---|---|---|---|
| 1. ACTIVO | Efectivo | 29.4 | 44.2 | 45.2 |
| 1. ACTIVO | Cuentas a cobrar | 87.6 | 99.2 | 99.2 |
| 1. ACTIVO | Existencias de mercancías | 103.1 | 124.1 | 123.3 |
| 1. ACTIVO | Gastos anticipados | 2.4 | 2.4 | 2.4 |
| 1. ACTIVO | Inmovilizado material (neto) | 44.4 | 56.1 | 56.4 |
| 1. ACTIVO | Total activo | 266.9 | 326.0 | 326.5 |
| 2. PASIVO | Proveedores | 72.3 | 89.1 | 73.7 |
| 2. PASIVO | Sueldos pendientes de pago | 5.7 | 6.7 | 7.3 |
| 2. PASIVO | Impuesto sobre beneficios a pagar | 3.8 | 4.9 | 3.8 |
| 2. PASIVO | Préstamo bancario | 42.0 | 49.0 | 35.5 |
| 2. PASIVO | Total pasivo | 123.8 | 149.7 | 120.3 |
| 3. PATRIMONIO NETO | Capital social | 25.0 | 25.0 | 25.0 |
| 3. PATRIMONIO NETO | Resultados acumulados | 118.1 | 151.3 | 181.2 |
| 3. PATRIMONIO NETO | Total patrimonio neto | 143.1 | 176.3 | 206.2 |
| 4. CONTROL | Activo − (Pasivo + Patrimonio) | 0.0 | 0.0 | 0.0 |

> **Conclusión:** El patrimonio pasó de 143 a 206 M de grivnas y el préstamo se redujo a 35,5 M. La empresa financia su crecimiento sobre todo con beneficios.

### 05. Estado de flujos de efectivo, método indirecto (2024, 2025, 9 meses de 2026)

**Pregunta:** ¿por qué con beneficios la caja crece más despacio? ¿Adónde va el efectivo?  
**Técnicas SQL:** movimiento de cuentas del periodo a partir de los asientos (sin saldos iniciales), montaje de CFO/CFI/CFF, conciliación con la variación de caja  
**Consulta:** [`queries/05_cash_flow_indirect.sql`](queries/05_cash_flow_indirect.sql)

| line | fy2024 | fy2025 | m9_2026 |
|---|---|---|---|
| Beneficio neto | 55.3 | 63.3 | 59.9 |
| + Amortización | 8.7 | 11.0 | 9.5 |
| − Aumento de cuentas a cobrar | -15.6 | -11.7 | 0.0 |
| − Aumento de existencias | -7.1 | -21.0 | 0.8 |
| − Aumento de gastos anticipados | 0.0 | 0.0 | 0.0 |
| + Aumento de proveedores y otros pasivos | 15.7 | 18.9 | -15.9 |
| FLUJO DE EFECTIVO DE EXPLOTACIÓN | 57.1 | 60.5 | 54.3 |
| Inversiones de capital | -10.2 | -22.6 | -9.8 |
| FLUJO DE EFECTIVO DE INVERSIÓN | -10.2 | -22.6 | -9.8 |
| Obtención (amortización) del préstamo | -18.0 | 7.0 | -13.5 |
| Pago de dividendos | -18.0 | -30.0 | -30.0 |
| FLUJO DE EFECTIVO DE FINANCIACIÓN | -36.0 | -23.0 | -43.5 |
| VARIACIÓN NETA DE CAJA (CFO + CFI + CFF) | 10.9 | 14.8 | 1.0 |
| Variación del saldo de la cuenta 1010 (control) | 10.9 | 14.8 | 1.0 |
| Diferencia | 0.0 | 0.0 | 0.0 |

> **Conclusión:** En 2025 el aumento de existencias (+21 M) y de cuentas a cobrar (+11,7 M) absorbió más de la mitad del beneficio neto, compensado en parte por el aumento de proveedores (+18,9 M). En 2026 el capital circulante dejó de crecer, pero la caja apenas subió (+1 M): 30 M se fueron a dividendos y 13,5 M a amortizar el préstamo. La conciliación con el saldo de caja cuadra al céntimo.

### 06. Flujo de efectivo por el método directo: cobros y pagos por partidas + conciliación con el método indirecto

**Pregunta:** ¿de qué se componen exactamente los cobros y los pagos?  
**Técnicas SQL:** autounión de las líneas de un mismo asiento (línea de caja × cuenta de contrapartida), clasificación de partidas con CASE  
**Consulta:** [`queries/06_cash_flow_direct.sql`](queries/06_cash_flow_direct.sql)

| cash_item | fy2024 | fy2025 | m9_2026 |
|---|---|---|---|
| 1. Cobros de clientes | 982.3 | 1148.4 | 924.4 |
| 2. Pagos a proveedores | -747.5 | -887.1 | -706.2 |
| 3. Pago de nóminas | -67.9 | -75.1 | -60.7 |
| 4. Alquiler | -28.8 | -31.1 | -25.2 |
| 5. Otros pagos operativos | -62.5 | -74.0 | -58.5 |
| 6. Impuesto sobre beneficios | -10.2 | -12.8 | -14.3 |
| 7. Intereses del préstamo | -8.3 | -7.7 | -5.2 |
| 8. Inversiones de capital | -10.2 | -22.6 | -9.8 |
| 9. Préstamo: obtención y amortización | -18.0 | 7.0 | -13.5 |
| 10. Dividendos | -18.0 | -30.0 | -30.0 |
| TOTAL variación de caja | 10.9 | 14.8 | 1.0 |

> **Conclusión:** El método directo da la misma variación de caja que el indirecto: 10,9 / 14,8 / 1,0 M de grivnas. La suma de las partidas operativas (1–7) coincide con el CFO de la consulta 05.

### 07. Ratios financieros por trimestre: liquidez, deuda, rentabilidad y rotación

**Pregunta:** ¿qué tan sólida y eficiente es la empresa y hacia dónde van los indicadores?  
**Técnicas SQL:** indicadores de los últimos 12 meses (LTM) con marco de ventana, balance en tabla dinámica por líneas, NULLIF  
**Consulta:** [`queries/07_financial_ratios.sql`](queries/07_financial_ratios.sql)

| quarter | current_ratio | quick_ratio | debt_to_equity | net_debt_to_ebitda | roe_ltm_pct | dso_days | dio_days | dpo_days | cash_conversion_cycle_days |
|---|---|---|---|---|---|---|---|---|---|
| 2024-Q4 | 2.69 | 1.43 | 0.29 | 0.15 | 38.6 | 32 | 50 | 35 | 47 |
| 2025-Q1 | 3.49 | 1.99 | 0.25 | -0.11 | 37.5 | 22 | 39 | 22 | 39 |
| 2025-Q2 | 3.56 | 2.15 | 0.36 | -0.10 | 35.9 | 23 | 40 | 24 | 39 |
| 2025-Q3 | 2.84 | 1.54 | 0.36 | 0.17 | 39.2 | 26 | 43 | 30 | 40 |
| 2025-Q4 | 2.66 | 1.42 | 0.28 | 0.05 | 35.9 | 31 | 51 | 37 | 46 |
| 2026-Q1 | 3.49 | 2.05 | 0.24 | -0.17 | 36.6 | 25 | 40 | 24 | 41 |
| 2026-Q2 | 3.65 | 2.17 | 0.19 | -0.24 | 37.2 | 26 | 42 | 25 | 44 |
| 2026-Q3 | 3.16 | 1.70 | 0.17 | -0.08 | 42.9 | 28 | 46 | 28 | 46 |

> **Conclusión:** Liquidez alta (ratio corriente cercano a 3), deuda neta casi nula frente al EBITDA, rentabilidad del patrimonio del 36–43 %. El ciclo de conversión de caja es de 39–47 días y se alarga en el cuarto trimestre por las existencias de temporada.

### 08. Vistas para Power BI: cuenta de resultados, balance y flujo de efectivo mensuales en formato «largo»

**Pregunta:** ¿cómo conectar los tres estados a BI para que la lógica quede en la base de datos y no se duplique en DAX?  
**Técnicas SQL:** CREATE VIEW, UNION ALL, formato «largo» (periodo × línea × valor), LAG de ventana para las variaciones del balance  
**Consulta:** [`queries/08_views_for_powerbi.sql`](queries/08_views_for_powerbi.sql)

| year | ebitda_mln |
|---|---|
| 2024 | 84.4 |
| 2025 | 95.9 |
| 2026 | 87.7 |

> **Conclusión:** Tres vistas en formato «largo» se conectan directamente a Power BI. La lógica de los informes queda en la base de datos y DAX solo se usa para visualizar.

## Estructura del repositorio

```
├── data/        plan de cuentas, libro de asientos, presupuesto (CSV)
├── sql/         01_schema.sql, 02_load.sql, 03_core_views.sql — vistas base
├── queries/     9 consultas: control, balance de sumas y saldos, cuenta de resultados, presupuesto vs real, balance, flujo de efectivo (2 métodos), ratios, vistas para BI
└── results/     resultados en CSV
```
