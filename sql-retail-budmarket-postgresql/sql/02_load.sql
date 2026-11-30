-- Загрузка CSV. Запускать из корня репозитория:  psql -d <база> -f sql/02_load.sql
SET search_path TO retail;
\copy stores          FROM 'data/stores.csv'          CSV HEADER
\copy categories      FROM 'data/categories.csv'      CSV HEADER
\copy sales_daily     FROM 'data/sales_daily.csv'     CSV HEADER
\copy traffic_daily   FROM 'data/traffic_daily.csv'   CSV HEADER
\copy sales_plan      FROM 'data/sales_plan.csv'      CSV HEADER
\copy stock_month_end FROM 'data/stock_month_end.csv' CSV HEADER
ANALYZE;
