SET GLOBAL local_infile = 1;
CREATE DATABASE IF NOT EXISTS shop;
USE shop;

DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS transactions;

CREATE TABLE customers (
  Id_client INT,
  Total_amount INT,
  Gender VARCHAR(1) NULL,
  Age INT NULL,
  Count_city INT,
  Response_communication INT,
  Communication_3month INT,
  Tenure INT
);

CREATE TABLE transactions (
  date_new VARCHAR(10),
  Id_check INT,
  ID_client INT,
  Count_products DECIMAL(10,3),
  Sum_payment DECIMAL(10,2)
);

LOAD DATA LOCAL INFILE 'C:/Users/kvolk/Downloads/customers.csv'
INTO TABLE shop.customers
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(Id_client, Total_amount, @gender, @age, Count_city,
 Response_communication, Communication_3month, Tenure)
SET Gender = NULLIF(@gender, ''),
    Age = NULLIF(@age, '');
    
SELECT COUNT(*), SUM(Gender IS NULL), SUM(Age IS NULL) FROM shop.customers;

LOAD DATA LOCAL INFILE 'C:/Users/kvolk/Downloads/transactions.csv'
INTO TABLE shop.transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

SELECT COUNT(*), COUNT(DISTINCT ID_client), MIN(Count_products), MAX(Count_products)
FROM shop.transactions;

ALTER TABLE shop.transactions ADD COLUMN date_real DATE;

SET SQL_SAFE_UPDATES = 0;
UPDATE shop.transactions SET date_real = STR_TO_DATE(date_new, '%d/%m/%Y');
SET SQL_SAFE_UPDATES = 1;

SELECT MIN(date_real), MAX(date_real), COUNT(DISTINCT date_real) FROM shop.transactions;

ALTER TABLE shop.transactions ADD COLUMN date_real DATE;

# (сначала я запускала не по одной строчке, но сервер слетел из-за долгого ожидания
# поэтому я прописала по одной, но оказалось, что он все таки загрузил данные,
# просто не показал)
 
SET SQL_SAFE_UPDATES = 0;

UPDATE shop.transactions SET date_real = '2015-06-01' WHERE date_new = '01/06/2015';
UPDATE shop.transactions SET date_real = '2015-07-01' WHERE date_new = '01/07/2015';
UPDATE shop.transactions SET date_real = '2015-08-01' WHERE date_new = '01/08/2015';
UPDATE shop.transactions SET date_real = '2015-09-01' WHERE date_new = '01/09/2015';
UPDATE shop.transactions SET date_real = '2015-10-01' WHERE date_new = '01/10/2015';
UPDATE shop.transactions SET date_real = '2015-11-01' WHERE date_new = '01/11/2015';
UPDATE shop.transactions SET date_real = '2015-12-01' WHERE date_new = '01/12/2015';
UPDATE shop.transactions SET date_real = '2016-01-01' WHERE date_new = '01/01/2016';
UPDATE shop.transactions SET date_real = '2016-02-01' WHERE date_new = '01/02/2016';
UPDATE shop.transactions SET date_real = '2016-03-01' WHERE date_new = '01/03/2016';
UPDATE shop.transactions SET date_real = '2016-04-01' WHERE date_new = '01/04/2016';
UPDATE shop.transactions SET date_real = '2016-05-01' WHERE date_new = '01/05/2016';
UPDATE shop.transactions SET date_real = '2016-06-01' WHERE date_new = '01/06/2016';

# непрерывные клиенты (80 клиентов)
# у которых в каждом из 13 месяцев есть операция

SELECT
    ID_client,
    ROUND(SUM(Sum_payment) / COUNT(DISTINCT Id_check), 2) AS avg_check,
    ROUND(SUM(Sum_payment) / COUNT(DISTINCT date_real), 2) AS avg_monthly_sum,
    COUNT(DISTINCT Id_check) AS operations_count
FROM shop.transactions
WHERE date_real BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY ID_client
HAVING COUNT(DISTINCT date_real) = 13
ORDER BY ID_client;

# делаю таблицу с показателями по месяцам

SELECT
    date_real AS month,
    COUNT(DISTINCT Id_check) AS operations,
    COUNT(DISTINCT ID_client) AS clients,
    ROUND(SUM(Sum_payment), 2) AS total_sum,
    ROUND(SUM(Sum_payment) / COUNT(DISTINCT Id_check), 2) AS avg_check,
    ROUND(COUNT(DISTINCT Id_check) * 100 / SUM(COUNT(DISTINCT Id_check)) OVER (), 2) AS ops_share_pct,
    ROUND(SUM(Sum_payment) * 100 / SUM(SUM(Sum_payment)) OVER (), 2) AS sum_share_pct
FROM shop.transactions
WHERE date_real BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY date_real
ORDER BY date_real;

# среднее количество клиентов и операций в месяц

SELECT
    ROUND(AVG(operations), 2) AS avg_operations_per_month,
    ROUND(AVG(clients), 2) AS avg_clients_per_month,
    ROUND(AVG(total_sum), 2) AS avg_sum_per_month,
    ROUND(SUM(total_sum) / SUM(operations), 2) AS avg_check_overall
FROM (
    SELECT
        date_real,
        COUNT(DISTINCT Id_check) AS operations,
        COUNT(DISTINCT ID_client) AS clients,
        SUM(Sum_payment) AS total_sum
    FROM shop.transactions
    WHERE date_real BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY date_real
) m;

# процентное соотношение m\f\na

SELECT
    t.date_real AS month,
    COALESCE(c.Gender, 'NA') AS gender,
    COUNT(DISTINCT t.Id_check) AS operations,
    ROUND(SUM(t.Sum_payment), 2) AS total_sum,
    ROUND(COUNT(DISTINCT t.Id_check) * 100
          / SUM(COUNT(DISTINCT t.Id_check)) OVER (PARTITION BY t.date_real), 2) AS ops_pct,
    ROUND(SUM(t.Sum_payment) * 100
          / SUM(SUM(t.Sum_payment)) OVER (PARTITION BY t.date_real), 2) AS sum_pct
FROM shop.transactions t
JOIN shop.customers c ON c.Id_client = t.ID_client
WHERE t.date_real BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY t.date_real, COALESCE(c.Gender, 'NA')
ORDER BY t.date_real, gender;

# с шагом 10 лет
SELECT
    age_group,
    COUNT(DISTINCT ID_client) AS clients,
    COUNT(DISTINCT Id_check) AS operations,
    ROUND(SUM(Sum_payment), 2) AS total_sum,
    ROUND(SUM(Sum_payment) / COUNT(DISTINCT Id_check), 2) AS avg_check,
    ROUND(COUNT(DISTINCT Id_check) * 100 / SUM(COUNT(DISTINCT Id_check)) OVER (), 2) AS ops_pct,
    ROUND(SUM(Sum_payment) * 100 / SUM(SUM(Sum_payment)) OVER (), 2) AS sum_pct
FROM (
    SELECT
        t.ID_client, t.Id_check, t.Sum_payment, c.Age,
        CASE
            WHEN c.Age IS NULL THEN 'NA'
            ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
        END AS age_group
    FROM shop.transactions t
    JOIN shop.customers c ON c.Id_client = t.ID_client
    WHERE t.date_real BETWEEN '2015-06-01' AND '2016-06-01'
) x
GROUP BY age_group
ORDER BY MIN(Age) IS NULL, MIN(Age);

# поквартально 
SELECT
    quarter,
    age_group,
    COUNT(DISTINCT ID_client) AS clients,
    COUNT(DISTINCT Id_check) AS operations,
    ROUND(SUM(Sum_payment), 2) AS total_sum,
    ROUND(SUM(Sum_payment) / COUNT(DISTINCT Id_check), 2) AS avg_check,
    ROUND(COUNT(DISTINCT Id_check) * 100
          / SUM(COUNT(DISTINCT Id_check)) OVER (PARTITION BY quarter), 2) AS ops_pct,
    ROUND(SUM(Sum_payment) * 100
          / SUM(SUM(Sum_payment)) OVER (PARTITION BY quarter), 2) AS sum_pct
FROM (
    SELECT
        t.ID_client, t.Id_check, t.Sum_payment, c.Age,
        CONCAT(YEAR(t.date_real), '-Q', QUARTER(t.date_real)) AS quarter,
        CASE
            WHEN c.Age IS NULL THEN 'NA'
            ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
        END AS age_group
    FROM shop.transactions t
    JOIN shop.customers c ON c.Id_client = t.ID_client
    WHERE t.date_real BETWEEN '2015-06-01' AND '2016-06-01'
) x
GROUP BY quarter, age_group
ORDER BY quarter, MIN(Age) IS NULL, MIN(Age);