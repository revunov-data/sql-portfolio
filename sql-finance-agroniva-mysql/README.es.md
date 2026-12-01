# AgroNiva: estados financieros de un grupo agrícola en SQL (MySQL)

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Proyecto de portafolio: bloque financiero para el grupo agrícola de mi dashboard de Power BI «AgroNiva». El libro de asientos se construye a partir de los datos operativos de la empresa: costes en las parcelas, cosecha y contratos de venta. A partir de él, SQL monta la cuenta de resultados, el balance y el estado de flujos de efectivo.

Lo que distingue al agronegocio y se muestra en el proyecto:
- **Ciclo contable de la cosecha:** los costes en el campo se acumulan en producción en curso, al cosecharse pasan a existencias de grano en almacén y al venderse se imputan al coste de ventas al coste medio por tonelada.
- **Campaña comercial** (julio–junio) en lugar del año natural.
- **Cuenta de resultados por cultivo:** dimensión analítica `crop` en los asientos.
- **Línea de crédito para la cosecha** y estacionalidad del capital circulante.
- **Economía unitaria:** coste por tonelada y rendimiento de equilibrio.
- **Escenario de tipo de cambio:** ingresos en dólares, costes en grivnas.

**Stack:** MySQL 8.0 · CTE recursiva en una vista · funciones de ventana (totales acumulados, LTM, MAX OVER) · WITH ROLLUP y GROUPING() · agregación condicional · vistas.

> Datos sintéticos, empresa ficticia. Importes en grivnas. Impuesto único del grupo 4.

## Datos

| Tabla | Filas | Contenido |
|---|---|---|
| `chart_of_accounts` | 16 | plan de cuentas con mapeo a las líneas de los informes |
| `journal_entries` | 666 | asientos: fecha, descripción, documento |
| `journal_lines` | 1 339 | líneas de asiento: cuenta, debe, haber, cultivo |
| `sales_contracts` | 162 | ventas: cultivo, canal, volumen, precio en USD, tipo de cambio |
| `harvest_results` | 20 | cosecha por cultivo y año: superficie, producción bruta, costes |

```mermaid
flowchart LR
    F[Costes en el campo] -->|D 1250 H 2100| WIP[Producción<br/>en curso]
    WIP -->|cosecha: D 1210 H 1250| FG[Grano en almacén]
    FG -->|venta: D 5000 H 1210| COGS[Coste de ventas]
    S[Contratos de venta] -->|D 1100 H 4000| REV[Ingresos]
```

## Cómo ejecutarlo

```bash
mysql -u root -p < sql/01_schema.sql
mysql --local-infile=1 -u root -p agroniva_fin < sql/02_load.sql    # desde la raíz del repositorio
mysql -u root -p agroniva_fin < sql/03_core_views.sql
mysql -u root -p agroniva_fin < queries/04_cash_flow_by_season.sql
```

## Informes y conclusiones clave

### 00. Control contable: cuadre de los asientos y ecuación del balance

**Pregunta:** ¿se puede confiar en informes construidos sobre el libro de asientos?  
**Técnicas SQL:** HAVING, subconsultas, agregación condicional  
**Consulta:** [`queries/00_integrity_checks.sql`](queries/00_integrity_checks.sql)

> **Conclusión:** Todos los asientos cuadran, el balance cierra en cada uno de los 33 meses y los ingresos contables coinciden con los de los contratos hasta la última grivna.

### 01. Cuenta de resultados por campaña comercial (julio–junio) y comparación de julio–septiembre de 2026 con 2025

**Pregunta:** ¿cuánto gana la empresa en un ciclo agrícola completo?  
**Técnicas SQL:** agregación por campaña con una vista-calendario, columnas a filas con UNION ALL  
**Consulta:** [`queries/01_pnl_by_season.sql`](queries/01_pnl_by_season.sql)

> **Conclusión:** La campaña 2025/26 es mucho más fuerte que la 2024/25: ingresos de 1 342 frente a 1 064 M de grivnas, margen bruto del 33 % frente al 22 % y beneficio neto de 328 frente a 119 M. La causa es la sequía de 2024: el coste por tonelada de la cosecha de 2024 fue alto. El primer trimestre de la campaña 2026/27 es más débil que el del año pasado (ingresos de 306 frente a 346 M).

### 02. Cuenta de resultados por segmento: ingresos, coste y margen bruto por cultivo y campaña

**Pregunta:** ¿qué cultivos ganan dinero y cuáles se venden casi a coste?  
**Técnicas SQL:** dimensión analítica en los asientos (crop), agregación condicional por cuentas y campañas, cuota sobre el total  
**Consulta:** [`queries/02_segment_pnl_by_crop.sql`](queries/02_segment_pnl_by_crop.sql)

> **Conclusión:** En la campaña 2024/25 el maíz se vendió con pérdidas (margen del −2 %) por la sequía. En 2025/26 lidera la colza: 164 M de beneficio bruto con un margen del 46 %. El trigo da el margen más bajo (22–25 %).

### 03. Balance en cinco fechas: se ve la estacionalidad del agronegocio

**Pregunta:** ¿cómo cambian a lo largo del año las existencias, los cultivos en curso y la deuda?  
**Técnicas SQL:** tabla dinámica por fechas con agregación condicional, totales de secciones con WITH ROLLUP, fila de control  
**Consulta:** [`queries/03_balance_sheet_seasonal.sql`](queries/03_balance_sheet_seasonal.sql)

> **Conclusión:** El balance «respira» con la campaña. Al 30 de junio la caja está ajustada, los cultivos en curso (producción en curso) rondan los 800 M y las deudas con proveedores, 240–250 M. Al 31 de diciembre la cosecha ya está en almacén (370–475 M) y hay 220–250 M de caja. No se pueden comparar balances de un grupo agrícola en distintas fechas del año sin tener en cuenta la estacionalidad.

### 04. Flujo de efectivo por el método indirecto para las campañas 2024/25 y 2025/26

**Pregunta:** ¿por qué una explotación rentable vive de la línea de crédito?  
**Técnicas SQL:** movimiento de cuentas del periodo a partir de los asientos, montaje de CFO/CFI/CFF con UNION ALL, conciliación con la variación de caja  
**Consulta:** [`queries/04_cash_flow_by_season.sql`](queries/04_cash_flow_by_season.sql)

> **Conclusión:** En 2024/25, con un beneficio de 119 M, la caja bajó 85 M: 75 M se fueron a cultivos en curso, 66 M a maquinaria y 110 M a dividendos. En 2025/26 el flujo operativo subió a 251 M y la caja aumentó 107 M. La conciliación con el saldo de la cuenta 1010 cuadra.

### 05. Estacionalidad: caja, línea de crédito y capital circulante (grano + cultivos en curso) a fin de cada mes

**Pregunta:** ¿cuándo es el pico de necesidad de financiación y basta el límite de la línea de crédito?  
**Técnicas SQL:** tabla dinámica por partidas del balance, MAX/MIN de ventana por campaña, indicador de pico  
**Consulta:** [`queries/05_working_capital_seasonality.sql`](queries/05_working_capital_seasonality.sql)

> **Conclusión:** El pico de deuda es en julio–septiembre, antes de la cosecha, cuando todos los costes están en el campo y la cosecha aún no se ha vendido. La caja mínima del periodo es de 20 M (agosto de 2025): el margen de seguridad es pequeño y conviene mantener el límite de la línea de crédito con reserva.

### 06. Economía unitaria por cultivo: coste por tonelada y por hectárea frente al precio de venta, rendimiento de equilibrio

**Pregunta:** ¿qué cultivos conviene sembrar a los precios actuales y cuánto hay que cosechar para no perder?  
**Técnicas SQL:** JOIN de la cosecha con las ventas de la campaña, precio medio ponderado, cálculo del punto de equilibrio  
**Consulta:** [`queries/06_unit_economics.sql`](queries/06_unit_economics.sql)

> **Conclusión:** El maíz de la cosecha 2024 da pérdidas: con 6,45 t/ha de rendimiento hacían falta 6,6 t/ha para cubrir costes. Las oleaginosas (colza, girasol) dan el mayor margen por tonelada, 5,5–7,9 mil grivnas, y alcanzan el equilibrio con solo 1,6–2 t/ha.

### 07. Escenario de tipo de cambio: cómo cambia el beneficio bruto de la campaña 2025/26 con el dólar a −10 % / +10 %

**Pregunta:** ¿cuánto depende el negocio de la grivna? (ingresos ligados al dólar, costes en grivnas)  
**Técnicas SQL:** tabla de escenarios con UNION ALL, CROSS JOIN, recálculo de ingresos, total con WITH ROLLUP  
**Consulta:** [`queries/07_fx_scenarios.sql`](queries/07_fx_scenarios.sql)

> **Conclusión:** Los ingresos están ligados al dólar y los costes ya se pagaron en grivnas, así que un cambio del 10 % en el tipo mueve el beneficio bruto de la campaña ±134 M de grivnas (cerca del 30 %). El margen bruto pasa del 33 % al 26 % si la grivna se aprecia un 10 %.

### 08. Ratios financieros a fin de trimestre: liquidez, endeudamiento y rentabilidad

**Pregunta:** ¿aguantará la empresa un año de mala cosecha?  
**Técnicas SQL:** sumas LTM con el marco de ventana ROWS 11 PRECEDING, balance en tabla dinámica, NULLIF  
**Consulta:** [`queries/08_financial_ratios.sql`](queries/08_financial_ratios.sql)

> **Conclusión:** El endeudamiento es bajo (deuda neta/EBITDA inferior a 1) y los intereses se cubren con holgura. La empresa aguantaría otro año de mala cosecha, pero la política de dividendos debería ligarse al resultado de la campaña.

### 09. Vista para Power BI: cuenta de resultados por cultivo y mes + consulta de ejemplo

**Pregunta:** ¿cómo entregar a BI la información por segmentos en una sola tabla?  
**Técnicas SQL:** CREATE VIEW, agregación condicional, COALESCE para los costes «no asignados»  
**Consulta:** [`queries/09_views_for_powerbi.sql`](queries/09_views_for_powerbi.sql)

> **Conclusión:** Vista «cultivo × mes» para Power BI: ingresos, coste de ventas y gastos generales. Los costes no asignados van en una fila aparte para no distorsionar el margen de los cultivos.

## Estructura del repositorio

```
├── data/        plan de cuentas, libro de asientos, contratos de venta, resultados de la cosecha (CSV)
├── sql/         01_schema.sql, 02_load.sql, 03_core_views.sql — calendario de campañas, cuenta de resultados, balance
└── queries/     10 consultas: control, cuenta de resultados por campaña y cultivo, balance, flujo de efectivo, estacionalidad, economía unitaria, escenario de tipo de cambio, ratios, vista
```
