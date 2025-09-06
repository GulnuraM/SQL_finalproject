CREATE DATABASE Customers_transactions;
UPDATE customers SET Gender = NULL WHERE Gender ='';
UPDATE customers SET Age = NULL WHERE Age ='';
ALTER TABLE Customers MODIFY AGE INT NULL;

SELECT * FROM customers;

SELECT * FROM Transactions;

CREATE TABLE Transactions
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products decimal(10,3),
Sum_payment decimal(10,2));

LOAD DATA INFILE "C:\ProgramData\MySQL\MySQL Server 8.0\Uploads\transactions.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\transactions.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SHOW VARIABLES LIKE 'secure_file_priv';

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/transactions.csv'
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;


# 1) список клиентов с непрерывной историей за год, то есть каждый месяц на регулярной основе без пропусков за указанный годовой период, 

WITH months_per_client AS (
    SELECT
        t.Id_client,
        YEAR(t.date_new) AS year,
        MONTH(t.date_new) AS month
    FROM transactions t
    GROUP BY t.Id_client, YEAR(t.date_new), MONTH(t.date_new)
),
count_months AS (
    SELECT
        Id_client,
        year,
        COUNT(DISTINCT month) AS active_months
    FROM months_per_client
    GROUP BY Id_client, year
)
SELECT c.Id_client, c.Total_amount, c.Gender, c.AGE, c.Tenure
FROM customers c
JOIN count_months cm 
    ON c.Id_client = cm.Id_client
WHERE cm.active_months = 12;

#топ клиенты по количеству уникальных месяцев

SELECT 
    Id_client,
    YEAR(date_new) AS year,
    COUNT(DISTINCT MONTH(date_new)) AS months_active
FROM transactions
GROUP BY Id_client, YEAR(date_new)
ORDER BY months_active DESC;

# средний чек за период с 01.06.2015 по 01.06.2016

 
SELECT 
    AVG(client_avg) AS avg_check
FROM (
    SELECT 
        Id_client,
        AVG(Sum_payment) AS client_avg
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY Id_client
) t;

# средняя сумма покупок за месяц

SELECT 
    AVG(client_month_sum) AS avg_client_monthly_sales
FROM (
    SELECT 
        Id_client,
        YEAR(date_new) AS year,
        MONTH(date_new) AS month,
        SUM(Sum_payment) AS client_month_sum
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY Id_client, YEAR(date_new), MONTH(date_new)
) t;

# количество всех операций по клиенту за период

SELECT 
    Id_client,
    COUNT(*) AS operations_count
FROM transactions
WHERE date_new >= '2015-06-01'
  AND date_new < '2016-06-01'
GROUP BY Id_client
ORDER BY operations_count DESC;


# информацию в разрезе месяцев: средняя сумма чека в месяц;

SELECT 
    YEAR(date_new) AS year,
    MONTH(date_new) AS month,
    AVG(Sum_payment) AS avg_check
FROM transactions
WHERE date_new >= '2015-06-01'
  AND date_new < '2016-06-01'
GROUP BY YEAR(date_new), MONTH(date_new)
ORDER BY year, month;

# информацию в разрезе месяцев: среднее количество операций в месяц;

SELECT 
    YEAR(date_new) AS year,
    MONTH(date_new) AS month,
    COUNT(*) AS operations_count
FROM transactions
WHERE date_new >= '2015-06-01'
  AND date_new < '2016-06-01'
GROUP BY YEAR(date_new), MONTH(date_new)
ORDER BY year, month;

# информацию в разрезе месяцев: среднее количество клиентов, которые совершали операции;

SELECT 
    YEAR(date_new) AS year,
    MONTH(date_new) AS month,
    COUNT(DISTINCT Id_client) AS active_clients
FROM transactions
WHERE date_new >= '2015-06-01'
  AND date_new < '2016-06-01'
GROUP BY YEAR(date_new), MONTH(date_new)
ORDER BY year, month;

# информацию в разрезе месяцев: долю от общего количества операций за год и долю в месяц от общей суммы операций;

WITH monthly_stats AS (
    SELECT 
        YEAR(date_new) AS year,
        MONTH(date_new) AS month,
        COUNT(*) AS operations_count,
        SUM(Sum_payment) AS amount_sum
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY YEAR(date_new), MONTH(date_new)
),
totals AS (
    SELECT 
        COUNT(*) AS total_ops,
        SUM(Sum_payment) AS total_amount
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
)
SELECT 
    m.year,
    m.month,
    m.operations_count,
    ROUND(m.operations_count / t.total_ops, 4) AS share_of_ops,
    m.amount_sum,
    ROUND(m.amount_sum / t.total_amount, 4) AS share_of_amount
FROM monthly_stats m
CROSS JOIN totals t
ORDER BY m.year, m.month;

# информацию в разрезе месяцев: вывести % соотношение M/F/NA в каждом месяце с их долей затрат;

WITH monthly_gender AS (
    SELECT 
        YEAR(t.date_new) AS year,
        MONTH(t.date_new) AS month,
        c.Gender,
        COUNT(*) AS operations_count,
        SUM(t.Sum_payment) AS amount_sum
    FROM transactions t
    JOIN customers c ON t.Id_client = c.Id_client
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY YEAR(t.date_new), MONTH(t.date_new), c.Gender
),
monthly_totals AS (
    SELECT 
        year,
        month,
        SUM(operations_count) AS total_ops,
        SUM(amount_sum) AS total_amount
    FROM monthly_gender
    GROUP BY year, month
)
SELECT 
    m.year,
    m.month,
    m.Gender,
    m.operations_count,
    ROUND(m.operations_count / t.total_ops * 100, 2) AS ops_share_pct,
    m.amount_sum,
    ROUND(m.amount_sum / t.total_amount * 100, 2) AS amount_share_pct
FROM monthly_gender m
JOIN monthly_totals t 
    ON m.year = t.year AND m.month = t.month
ORDER BY m.year, m.month, m.Gender;

# возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации, 
# с параметрами сумма и количество операций за весь период, и поквартально - средние показатели и %.

WITH client_groups AS (
    SELECT
        Id_client,
        CASE 
            WHEN AGE IS NULL THEN 'NA'
            ELSE CONCAT(FLOOR(AGE/10)*10, '-', FLOOR(AGE/10)*10 + 9)
        END AS age_group
    FROM customers
),
tx_with_group AS (
    SELECT 
        t.Id_client,
        g.age_group,
        t.date_new,
        t.Sum_payment
    FROM transactions t
    JOIN client_groups g ON t.Id_client = g.Id_client
),
quarterly_stats AS (
    SELECT 
        YEAR(t.date_new) AS year,
        QUARTER(t.date_new) AS quarter,
        t.age_group,
        COUNT(*) AS operations_count,
        SUM(t.Sum_payment) AS total_amount,
        AVG(t.Sum_payment) AS avg_check
    FROM tx_with_group t
    GROUP BY YEAR(t.date_new), QUARTER(t.date_new), t.age_group
),
quarter_totals AS (
    SELECT 
        year,
        quarter,
        SUM(operations_count) AS total_ops,
        SUM(total_amount) AS total_amount
    FROM quarterly_stats
    GROUP BY year, quarter
)
SELECT 
    q.year,
    q.quarter,
    q.age_group,
    q.operations_count,
    ROUND(q.operations_count / t.total_ops * 100, 2) AS ops_share_pct,
    q.total_amount,
    ROUND(q.total_amount / t.total_amount * 100, 2) AS amount_share_pct,
    q.avg_check
FROM quarterly_stats q
JOIN quarter_totals t 
    ON q.year = t.year AND q.quarter = t.quarter
ORDER BY q.year, q.quarter, q.age_group;

