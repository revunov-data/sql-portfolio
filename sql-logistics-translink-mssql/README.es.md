# TransLink: analítica operativa de transporte en T-SQL (Microsoft SQL Server)

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Proyecto de portafolio: análisis de 36 000 envíos de una empresa logística en 2025–2026. Entrega a tiempo, rentabilidad de rutas, concentración de clientes, utilización de la flota, exceso de consumo de combustible y reparaciones. Los mismos datos se usan en mi dashboard de Power BI «TransLink».

**Stack:** Microsoft SQL Server 2017+ · T-SQL · CTE (incluida una recursiva) · funciones de ventana · CROSS APPLY · PIVOT · gaps-and-islands · columnas calculadas · procedimiento almacenado · vistas.

> Datos sintéticos: empresa ficticia, importes en grivnas.

## Datos

| Tabla | Filas | Contenido |
|---|---|---|
| `shipments` | 36 347 | envíos: cliente, ruta, vehículo, peso, kilometraje, ingresos, costes, entrega prevista/real |
| `routes` | 15 | rutas con coordenadas y tipo (nacional / internacional) |
| `vehicles` | 92 | flota: tipo, capacidad de carga, consumo normativo, año de fabricación |
| `clients` | 20 | clientes y sector |
| `maintenance` | 1 932 | reparaciones e inactividad por vehículo y mes |

```mermaid
erDiagram
    clients ||--o{ shipments : client_id
    routes ||--o{ shipments : route_id
    vehicles ||--o{ shipments : vehicle_id
    vehicles ||--o{ maintenance : vehicle_id
```

## Cómo ejecutarlo

1. Ejecuta `sql/01_schema.sql` en SSMS o Azure Data Studio: crea la base de datos `TransLink` y las tablas.
2. Carga los datos (modo SQLCMD, ruta a la carpeta `data` en la máquina con SQL Server):
   ```
   sqlcmd -S localhost -E -i sql\02_load.sql -v DataPath="C:\projects\sql-logistics-translink\data"
   ```
3. Ejecuta las consultas de la carpeta `queries/`.

## Consultas y conclusiones clave

### 00. Control de calidad de los datos

**Pregunta:** ¿hay fechas ilógicas, kilometrajes a cero o discrepancias en el indicador OTD?  
**Técnicas SQL:** UNION ALL, CAST, agregación condicional SUM(CASE ...)  
**Consulta:** [`queries/00_data_quality.sql`](queries/00_data_quality.sql)

> **Conclusión:** El indicador «a tiempo» coincide totalmente con las fechas y no hay sobrecargas por encima de la capacidad. Los datos sirven para el análisis.

### 01. KPI mensuales de 2026: envíos, ingresos, OTD, margen, coste por km

**Pregunta:** ¿cómo funciona la empresa mes a mes?  
**Técnicas SQL:** DATEFROMPARTS, agregados, CAST a DECIMAL, LAG para el crecimiento  
**Consulta:** [`queries/01_monthly_kpi.sql`](queries/01_monthly_kpi.sql)

> **Conclusión:** En 2026 el margen de los viajes pasó del 13,6 % en enero al 16,1 % en septiembre. El OTD subió del 91,9 % al 95–96 % a partir de abril y el coste por km crece despacio (48,2 → 49,9 grivnas).

### 02. Entrega a tiempo (OTD) por ruta: peores rutas y desfase respecto al objetivo del 95 %

**Pregunta:** ¿dónde llegamos tarde con más frecuencia?  
**Técnicas SQL:** JOIN, RANK() OVER, CASE, HAVING  
**Consulta:** [`queries/02_otd_by_route.sql`](queries/02_otd_by_route.sql)

> **Conclusión:** Las cinco rutas internacionales están por debajo del objetivo del 95 % (89–91 %) y todas las nacionales, por encima del 96 %. El problema es sistémico: frontera y aduana, no conductores concretos.

### 03. Rentabilidad de las rutas: margen, ingresos y beneficio por km, cuartil

**Pregunta:** ¿qué rutas sostienen a la empresa y cuáles trabajan «a cero»?  
**Técnicas SQL:** agregados, NTILE(4), cuota sobre el total con SUM() OVER ()  
**Consulta:** [`queries/03_route_profitability.sql`](queries/03_route_profitability.sql)

> **Conclusión:** Leópolis → Rzeszów (margen del 3,4 %) y Leópolis → Odesa (6,1 %) trabajan casi a cero. Odesa → Bucarest, con un margen del 27 % y 86 M de ingresos, es la que más aporta.

### 04. Análisis ABC de clientes por ingresos de 2026 y crecimiento frente a 2025 (enero–septiembre)

**Pregunta:** ¿de quién dependen los ingresos y quién crece?  
**Técnicas SQL:** cuota acumulada SUM() OVER (ORDER BY ... ROWS UNBOUNDED PRECEDING), agregación condicional  
**Consulta:** [`queries/04_client_abc.sql`](queries/04_client_abc.sql)

> **Conclusión:** Cinco clientes generan el 73 % de los ingresos (clase A); el mayor es PharmaLux (23 %). Una concentración tan alta es un riesgo: perder un solo cliente golpearía notablemente los ingresos.

### 05. Retrasos: cuántos días llegamos tarde, por tipo de ruta y temporada

**Pregunta:** ¿llegamos tarde más a menudo en invierno? ¿Cuánto?  
**Técnicas SQL:** DATEDIFF, CASE por mes (temporada), AVG sobre un subconjunto  
**Consulta:** [`queries/05_delay_analysis.sql`](queries/05_delay_analysis.sql)

> **Conclusión:** En invierno la cuota de retrasos sube al 13,7 % en las rutas internacionales y al 6,5 % en las nacionales. Conviene revisar los plazos de entrega de invierno.

### 06. Series de retrasos consecutivos por cliente (problema de «islas»)

**Pregunta:** qué clientes tuvieron 3+ retrasos seguidos: necesitan una llamada del gestor de cuenta  
**Técnicas SQL:** diferencia de dos ROW_NUMBER para identificar series (gaps-and-islands)  
**Consulta:** [`queries/06_late_streaks.sql`](queries/06_late_streaks.sql)

> **Conclusión:** 5 clientes tuvieron en 2026 series de 3 retrasos seguidos, entre ellos los clave PharmaLux e HydroSupply.

### 07. Utilización de la flota por tipo de vehículo: cuota de días en viaje (2026)

**Pregunta:** ¿hay suficientes vehículos y dónde está parada la maquinaria?  
**Técnicas SQL:** calendario con CTE recursiva, JOIN por rango de fechas, COUNT(DISTINCT) de días-vehículo  
**Consulta:** [`queries/07_fleet_utilization.sql`](queries/07_fleet_utilization.sql)

> **Conclusión:** Los camiones articulados y frigoríficos están al 95–98 %: la flota trabaja al límite y hacen falta más vehículos. Los camiones de 10 t y las furgonetas rondan el 70 %; ahí hay reserva.

### 08. Exceso de consumo de combustible: consumo real en l/100 km frente a la norma por vehículo

**Pregunta:** qué vehículos «beben» más de la norma: revisar la mecánica y a los conductores  
**Técnicas SQL:** agregado por vehículo, comparación con la norma, TOP con ORDER BY, cálculo de la antigüedad  
**Consulta:** [`queries/08_fuel_efficiency.sql`](queries/08_fuel_efficiency.sql)

> **Conclusión:** El exceso medio de consumo es de cerca del 4 % sobre la norma y los peores vehículos llegan al 6 % (camiones de 10 t). Los que más se exceden son candidatos a diagnóstico.

### 09. Coste de reparaciones e inactividad según la antigüedad del vehículo

**Pregunta:** ¿cuándo sale más a cuenta renovar la flota?  
**Técnicas SQL:** CROSS APPLY para un grupo calculado, agregados, coste por km recorrido  
**Consulta:** [`queries/09_maintenance_by_age.sql`](queries/09_maintenance_by_age.sql)

> **Conclusión:** Los vehículos de 8+ años cuestan en reparaciones 2,6 veces más que los nuevos (367 mil frente a 140 mil grivnas) y están parados 2,5 veces más tiempo. Un argumento para un programa de renovación de la flota.

### 10. Tabla dinámica: ingresos por servicio y trimestre (operador PIVOT)

**Pregunta:** ¿qué servicios crecen más rápido?  
**Técnicas SQL:** PIVOT, DATEPART(QUARTER), concatenación de cadenas  
**Consulta:** [`queries/10_pivot_service_quarter.sql`](queries/10_pivot_service_quarter.sql)

> **Conclusión:** El que más crece es FTL: de 60 a 80 M de grivnas en el tercer trimestre frente al año anterior. El exprés también crece, pero desde una base pequeña.

### 11. Top 3 clientes en cada ruta internacional (2026)

**Pregunta:** quiénes son los principales clientes del transporte internacional: con ellos negociamos contratos a largo plazo  
**Técnicas SQL:** CROSS APPLY con TOP (n): «top N por grupo»  
**Consulta:** [`queries/11_top_clients_per_route.sql`](queries/11_top_clients_per_route.sql)

> **Conclusión:** Para cada ruta internacional, sus tres clientes principales. Con ellos negociamos contratos anuales y tarifas fijas.

### 12. Ingresos acumulados en el año: 2026 frente a 2025

**Pregunta:** ¿cuánto adelantamos al año pasado en cada mes?  
**Técnicas SQL:** total acumulado SUM() OVER (PARTITION BY ... ORDER BY ... ROWS UNBOUNDED PRECEDING), autounión por mes  
**Consulta:** [`queries/12_running_total.sql`](queries/12_running_total.sql)

> **Conclusión:** La ventaja sobre el año pasado crece: +16 % en enero y +24 % acumulado a septiembre.

### 13. Procedimiento almacenado: informe por rutas para cualquier periodo

**Pregunta:** ¿cómo dar a los planificadores un informe sin escribir SQL?  
**Técnicas SQL:** CREATE OR ALTER PROCEDURE, parámetros con valores por defecto, validación de la entrada, THROW  
**Consulta:** [`queries/13_proc_route_report.sql`](queries/13_proc_route_report.sql)

> **Conclusión:** El procedimiento devuelve el informe por rutas para cualquier periodo y comprueba que las fechas sean correctas. Al planificador le basta con llamarlo con parámetros.

### 14. Vista para Power BI: envíos + tablas de referencia + campos calculados

**Pregunta:** ¿cómo entregar a BI una tabla plana con las métricas listas?  
**Técnicas SQL:** CREATE OR ALTER VIEW, JOIN de tablas de referencia, DATEDIFF, IIF  
**Consulta:** [`queries/14_view_for_powerbi.sql`](queries/14_view_for_powerbi.sql)

> **Conclusión:** Vista plana para Power BI: con las tablas de referencia ya unidas y el beneficio y el retraso calculados.

## Estructura del repositorio

```
├── data/        archivos CSV (UTF-8)
├── sql/         01_schema.sql — base de datos, tablas, índices; 02_load.sql — BULK INSERT
└── queries/     15 consultas: analítica, procedimiento, vista para BI
```
