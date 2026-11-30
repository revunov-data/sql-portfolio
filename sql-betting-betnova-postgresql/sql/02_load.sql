-- Загрузка CSV. Запускать из корня репозитория:  psql -d <база> -f sql/02_load.sql
SET search_path TO betting;
\copy players         FROM 'data/players.csv'         CSV HEADER
\copy bets_daily      FROM 'data/bets_daily.csv'      CSV HEADER
\copy deposits        FROM 'data/deposits.csv'        CSV HEADER
\copy withdrawals     FROM 'data/withdrawals.csv'     CSV HEADER
\copy bonuses         FROM 'data/bonuses.csv'         CSV HEADER
\copy marketing_spend FROM 'data/marketing_spend.csv' CSV HEADER
ANALYZE;
