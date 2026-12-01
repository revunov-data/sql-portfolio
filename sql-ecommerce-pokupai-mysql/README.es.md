# Tienda online «Pokupai»: ventas, embudo, cesta y fidelización en SQL (MySQL)

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇺🇦 Українська](README.uk.md) · [🇷🇺 Русский](README.ru.md)

Proyecto de portafolio: analítica de e-commerce de enero de 2024 a septiembre de 2026. Embudo del sitio web, compras repetidas y cohortes, análisis ABC, análisis de cesta (support / confidence / lift), RFM, devoluciones, efecto de los descuentos e impacto de la velocidad de entrega en la fidelización.

**Stack:** MySQL 8.0 · CTE · funciones de ventana · WITH ROLLUP / GROUPING() · GROUP_CONCAT · EXISTS · procedimiento almacenado · vistas · LOAD DATA.

> Datos sintéticos: tienda ficticia, importes en grivnas.

## Datos

| Tabla | Filas | Contenido |
|---|---|---|
| `customers` | 14 000 | región, género, año de nacimiento, canal de captación |
| `products` | 240 | productos de 8 categorías: precio, coste, marca |
| `orders` | 24 967 | pedidos: fecha, estado, dispositivo, descuento, fecha de entrega, pago |
| `order_items` | 47 496 | líneas del pedido: cantidad, precio con descuento, coste |
| `returns` | 1 210 | devoluciones con motivo e importe |
| `funnel_daily` | 9 994 | embudo del sitio web por día × dispositivo × fuente de tráfico |

```mermaid
erDiagram
    customers ||--o{ orders : customer_id
    orders ||--|{ order_items : order_id
    products ||--o{ order_items : product_id
    orders ||--o{ returns : order_id
```

## Cómo ejecutarlo

```bash
mysql -u root -p < sql/01_schema.sql
mysql --local-infile=1 -u root -p pokupai < sql/02_load.sql   # desde la raíz del repositorio; en el servidor SET GLOBAL local_infile = 1
mysql -u root -p pokupai < queries/06_market_basket.sql
```

## Consultas y conclusiones clave

### 00. Control de calidad de los datos

**Pregunta:** ¿hay pedidos sin líneas, entregas anteriores al pedido o ventas por debajo del coste?  
**Técnicas SQL:** UNION ALL, NOT EXISTS, SUM(condición) — en MySQL una expresión booleana se suma como 0/1  
**Consulta:** [`queries/00_data_quality.sql`](queries/00_data_quality.sql)

> **Conclusión:** No hay pedidos sin líneas ni entregas anteriores al pedido. Pero 2 047 líneas se vendieron por debajo del coste: son descuentos del 15–20 % en electrónica de bajo margen (más detalle en la consulta 09).

### 01. Ventas mensuales de 2026: pedidos, ingresos, ticket medio, cuota de cancelaciones y devoluciones

**Pregunta:** ¿cómo crece la tienda y cuánto perdemos con las cancelaciones?  
**Técnicas SQL:** DATE_FORMAT, agregados condicionales (CASE), LAG  
**Consulta:** [`queries/01_monthly_sales.sql`](queries/01_monthly_sales.sql)

> **Conclusión:** Ingresos estables de 6,5–7,5 M de grivnas al mes, ticket medio de unas 7,3 mil grivnas, margen del 14–15 %. Las cancelaciones (5–7 %) y las devoluciones (4–6 %) suman cerca del 10 % de los pedidos.

### 02. Embudo del sitio web: sesiones → vista de producto → carrito → checkout → pedido (2026)

**Pregunta:** ¿en qué paso y en qué dispositivo perdemos compradores?  
**Técnicas SQL:** agregados por paso, conversiones entre pasos, WITH ROLLUP para el total  
**Consulta:** [`queries/02_funnel_conversion.sql`](queries/02_funnel_conversion.sql)

> **Conclusión:** La app convierte 2,2 veces mejor que la web móvil (4,0 % frente a 1,85 %). La gran pérdida en móvil está en el checkout: solo el 46 % de quienes lo empiezan completan el pedido. Simplificar el pago en móvil es la palanca de crecimiento más barata.

### 03. Compras repetidas: cuota de clientes que vuelven y tiempo hasta el segundo pedido por canal de captación

**Pregunta:** ¿qué canal trae compradores fieles?  
**Técnicas SQL:** ROW_NUMBER por cliente, LEAD para la fecha del siguiente pedido, DATEDIFF  
**Consulta:** [`queries/03_repeat_purchase.sql`](queries/03_repeat_purchase.sql)

> **Conclusión:** Repite compra el 39–44 % de los clientes y el segundo pedido llega de media a los 80 días. Los canales apenas difieren; el mejor es el tráfico directo.

### 04. Cohortes trimestrales: cuántos clientes volvieron a los 90, 180 y 365 días

**Pregunta:** ¿mejora con el tiempo la retención de los clientes nuevos?  
**Técnicas SQL:** cohorte con CONCAT(YEAR, QUARTER), EXISTS correlacionado, cuotas condicionales  
**Consulta:** [`queries/04_cohort_retention.sql`](queries/04_cohort_retention.sql)

> **Conclusión:** El regreso a 90 días es del 27–31 % y a un año del 41–45 %; la retención es estable entre cohortes. Es momento de probar un programa de fidelización para subir ese listón.

### 05. Análisis ABC de productos por beneficio bruto de 2026

**Pregunta:** ¿cuántos productos generan el 80 % del beneficio y cuáles son la «cola»?  
**Técnicas SQL:** suma acumulada con ventana, CASE, total por clases  
**Consulta:** [`queries/05_abc_products.sql`](queries/05_abc_products.sql)

> **Conclusión:** La mitad del surtido (122 de 240 productos) genera el 80 % del beneficio bruto, y los 53 productos de clase C solo el 5 %. Candidatos a retirar o a revisar su precio.

### 06. Análisis de cesta: qué categorías se compran juntas (support, confidence, lift)

**Pregunta:** ¿qué ofrecer en el bloque «Comprados juntos habitualmente»?  
**Técnicas SQL:** autounión de las líneas del pedido, métricas de reglas de asociación, LIMIT  
**Consulta:** [`queries/06_market_basket.sql`](queries/06_market_basket.sql)

> **Conclusión:** Más de la mitad de los pedidos (53 %) incluye varias categorías. Los vínculos más fuertes: infantil + belleza (lift 2,0), cocina + hogar (1,7), portátiles + gadgets (1,6). De ahí sale el bloque «Comprados juntos».

### 07. Segmentación RFM de clientes a 30.09.2026

**Pregunta:** ¿a quién enviar cada campaña de email?  
**Técnicas SQL:** NTILE(5), segmentos con CASE, cuotas con ventana  
**Consulta:** [`queries/07_rfm_segments.sql`](queries/07_rfm_segments.sql)

> **Conclusión:** Segmentos para email: «En riesgo de abandono» — descuento de reactivación, «Nuevos» — serie de bienvenida, «Campeones» — acceso anticipado a promociones.

### 08. Devoluciones: cuota de devoluciones por categoría, motivo principal e ingresos perdidos

**Pregunta:** ¿dónde golpean más las devoluciones al dinero y por qué?  
**Técnicas SQL:** dos niveles de agregación, ROW_NUMBER para el motivo principal, LEFT JOIN  
**Consulta:** [`queries/08_returns_analysis.sql`](queries/08_returns_analysis.sql)

> **Conclusión:** Los portátiles y smartphones se devuelven en el 5,6 % de los casos, el doble que otras categorías, lo que suma 5,1 M de grivnas en devoluciones. El motivo principal es «no encajaban las características»: hacen falta fichas detalladas y comparadores de modelos.

### 09. Descuentos: cómo influye el tamaño del descuento en el ticket, el margen y el número de artículos

**Pregunta:** ¿se amortizan las promociones?  
**Técnicas SQL:** agrupación en tramos con CASE, agregados a nivel de pedido mediante subconsulta  
**Consulta:** [`queries/09_discount_effect.sql`](queries/09_discount_effect.sql)

> **Conclusión:** Un descuento del 15–20 % reduce el ticket un 18 % y deja el margen casi a cero (0,1 % frente al 17,6 % sin descuento), sin aumentar el número de artículos por pedido. Las grandes promociones, tal como están, no se amortizan.

### 10. Velocidad de entrega y fidelización: ¿vuelven los clientes tras una entrega lenta?

**Pregunta:** ¿merece la pena invertir en acelerar la entrega en las regiones?  
**Técnicas SQL:** primera compra con ROW_NUMBER, DATEDIFF, EXISTS, agrupación por región y velocidad  
**Consulta:** [`queries/10_delivery_speed_loyalty.sql`](queries/10_delivery_speed_loyalty.sql)

> **Conclusión:** Tras una entrega en 1–2 días vuelve el 47 % de los clientes; tras 4+ días, el 35 %. Acelerar la entrega en el Este y el Oeste influye directamente en las ventas repetidas.

### 11. Top 3 productos de cada categoría por ingresos de 2026

**Pregunta:** ¿qué poner en la página principal de cada categoría?  
**Técnicas SQL:** ROW_NUMBER() OVER (PARTITION BY ...), filtro por posición en una subconsulta  
**Consulta:** [`queries/11_top_products_per_category.sql`](queries/11_top_products_per_category.sql)

> **Conclusión:** Los más vendidos de cada categoría: una lista lista para escaparates y campañas publicitarias.

### 12. Ingresos por categoría y año con subtotales (enero–septiembre)

**Pregunta:** ¿qué categorías crecen más rápido que la tienda en conjunto?  
**Técnicas SQL:** agregación condicional por años, WITH ROLLUP, GROUPING()  
**Consulta:** [`queries/12_rollup_category_year.sql`](queries/12_rollup_category_year.sql)

> **Conclusión:** La tienda creció un 18 %. Lo que más crece es infantil (+23 %), belleza (+22 %) y cocina (+21 %); lo que menos, hogar (+14 %).

### 13. Categoría de la primera compra y valor del cliente a 12 meses

**Pregunta:** ¿por qué categoría conviene captar a los nuevos clientes y dónde rinde más la publicidad?  
**Técnicas SQL:** varias CTE, categoría principal del pedido con ROW_NUMBER, intervalos de fechas  
**Consulta:** [`queries/13_entry_category_ltv.sql`](queries/13_entry_category_ltv.sql)

> **Conclusión:** Un cliente que llegó por los portátiles aporta en un año 3,5 mil grivnas de beneficio bruto, 2,6 veces más que uno que llegó por belleza (1,35 mil). La frecuencia de compra es igual en todos (unos 1,8 pedidos); la diferencia está en el ticket. La publicidad de captación rinde más con la tecnología.

### 14. Procedimiento almacenado «ficha del cliente» para atención al cliente

**Pregunta:** ¿cómo puede un operador ver rápido el historial de un cliente por su ID?  
**Técnicas SQL:** CREATE PROCEDURE, parámetro IN, DELIMITER, varios conjuntos de resultados, SIGNAL  
**Consulta:** [`queries/14_procedure_customer_card.sql`](queries/14_procedure_customer_card.sql)

> **Conclusión:** El procedimiento muestra al operador el perfil del cliente y sus 5 últimos pedidos en una sola llamada. Para un ID inexistente devuelve un error claro.

## Estructura del repositorio

```
├── data/        archivos CSV (UTF-8)
├── sql/         01_schema.sql — tablas, claves, índices; 02_load.sql — carga y vista v_order_lines
└── queries/     15 consultas, incluido el procedimiento almacenado
```
