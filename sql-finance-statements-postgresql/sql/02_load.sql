-- Загрузка CSV. Запускать из корня репозитория:  psql -d <база> -f sql/02_load.sql
SET search_path TO fin;
\copy chart_of_accounts FROM 'data/chart_of_accounts.csv' CSV HEADER
\copy journal_entries   FROM 'data/journal_entries.csv'   CSV HEADER
\copy journal_lines     FROM 'data/journal_lines.csv'     CSV HEADER
\copy budget_pnl        FROM 'data/budget_pnl.csv'        CSV HEADER
ANALYZE;
