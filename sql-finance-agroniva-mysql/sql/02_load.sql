-- Загрузка CSV:  mysql --local-infile=1 -u root -p agroniva_fin < sql/02_load.sql   (из корня репозитория)
USE agroniva_fin;
SET FOREIGN_KEY_CHECKS = 0;
LOAD DATA LOCAL INFILE 'data/chart_of_accounts.csv' INTO TABLE chart_of_accounts
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/journal_entries.csv' INTO TABLE journal_entries
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/journal_lines.csv' INTO TABLE journal_lines
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (line_id, entry_id, account_code, debit, credit, @crop)
  SET crop = NULLIF(@crop, '');
LOAD DATA LOCAL INFILE 'data/sales_contracts.csv' INTO TABLE sales_contracts
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/harvest_results.csv' INTO TABLE harvest_results
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
SET FOREIGN_KEY_CHECKS = 1;
SELECT COUNT(*) AS journal_lines_loaded FROM journal_lines;
