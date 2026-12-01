# Portafolio SQL — Mykhailo Revunov

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Seis proyectos SQL con datos de negocio sintéticos y realistas: analítica de producto y ventas, y estados financieros construidos a partir de asientos de partida doble.

**Portafolio de Power BI:** [revunov-data.github.io](https://revunov-data.github.io/es/) — dashboards interactivos de las mismas empresas.

| # | Proyecto | Negocio | SGBD | Contenido |
|---|---|---|---|---|
| 1 | [BudMarket — analítica de una cadena de bricolaje](sql-retail-budmarket-postgresql/README.es.md) | Cadena de hipermercados de bricolaje | PostgreSQL | Like-for-like, presupuesto vs real, análisis ABC, estacionalidad, rotación de existencias · CTE, funciones de ventana, GROUPING SETS |
| 2 | [BetNova — retención, LTV, segmentación](sql-betting-betnova-postgresql/README.es.md) | Casa de apuestas | PostgreSQL | Cohortes, LTV frente a CAC, RFM, abandono, abuso de bonos · gaps-and-islands, NTILE, PERCENTILE_CONT |
| 3 | [TransLink — analítica operativa de transporte](sql-logistics-translink-mssql/README.es.md) | Logística | MS SQL Server | Entrega a tiempo, rentabilidad de rutas, series de retrasos, utilización de la flota · T-SQL, CROSS APPLY, PIVOT, CTE recursiva, procedimiento |
| 4 | [«Pokupai» — e-commerce](sql-ecommerce-pokupai-mysql/README.es.md) | Tienda online | MySQL 8 | Embudo, compras repetidas, análisis de cesta, descuentos, devoluciones · WITH ROLLUP, procedimiento almacenado |
| 5 | [TechnoDistribución — tres estados financieros](sql-finance-statements-postgresql/README.es.md) | Distribuidor de electrónica | PostgreSQL | Cuenta de resultados, balance, flujo de efectivo (indirecto y directo) a partir de asientos, presupuesto vs real, ratios |
| 6 | [AgroNiva — finanzas de un grupo agrícola](sql-finance-agroniva-mysql/README.es.md) | Agronegocio | MySQL 8 | Cuenta de resultados por campaña y cultivo, producción en curso → existencias → coste de ventas, capital circulante, economía unitaria, escenarios de tipo de cambio |

Cada carpeta contiene: README (preguntas de negocio, esquema de datos, conclusiones clave) en inglés, español, ucraniano y ruso, `sql/` (esquema y carga), `queries/` (consultas analíticas), `data/` (CSV). Los proyectos en PostgreSQL incluyen además `results/` con los resultados de las consultas.

> Todos los datos son sintéticos y las empresas, ficticias.
