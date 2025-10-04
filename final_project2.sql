#Используя данные таблиц customer_info.xlsx (информация о клиентах) и transactions_info.xlsx (информация о транзакциях за период с 01.06.2015 по 01.06.2016), нужно вывести:
#1. список клиентов с непрерывной историей за год, то есть каждый месяц на регулярной основе без пропусков за указанный годовой период, средний чек за период с 01.06.2015 по 01.06.2016, средняя сумма покупок за месяц, количество всех операций по клиенту за период;

CREATE DATABASE final_project2;
UPDATE customers SET Gender = NULL WHERE Gender = "";
UPDATE customers SET Age = NULL WHERE Age = "";
ALTER TABLE customers MODIFY Age INT Null;
SELECT*FROM customers;

CREATE TABLE Transactions
(date_new DATE,
id_check INT,
ID_client INT,
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2)
);
LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SHOW VARIABLES LIKE 'secure_file_priv';

SELECT c.ID_client, SUM(t.Sum_payment)/12 AS avg_payment_per_month, AVG(t.Sum_payment) AS avg_payment_per_period, COUNT(t.id_check) AS count_all_check 
FROM customers c
JOIN transactions t ON c.Id_client = t.ID_client
WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
GROUP BY Id_client
ORDER BY Id_client;

#информацию в разрезе месяцев:
#2. средняя сумма чека в месяц;

SELECT DATE_FORMAT(date_new, '%Y-%m') AS ym, ROUND(SUM(sum_payment) / COUNT(DISTINCT id_check), 2) AS avg_check
FROM transactions
GROUP BY ym
ORDER BY ym;

#3. среднее количество операций в месяц;

SELECT DATE_FORMAT(date_new, '%Y-%m') AS ym, ROUND(COUNT(id_check) / COUNT(DISTINCT Id_client), 2) AS avg_count
FROM transactions
GROUP BY ym
ORDER BY ym;

#4. среднее количество клиентов, которые совершали операции;

WITH monthly_clients AS (
    SELECT DATE_FORMAT(date_new, '%Y-%m') AS ym, COUNT(DISTINCT id_client) AS clients_per_month
    FROM transactions
    GROUP BY ym
)
SELECT ym, clients_per_month, ROUND(AVG(clients_per_month) OVER (), 2) AS avg_clients_overall
FROM monthly_clients
ORDER BY ym;

#5. долю от общего количества операций за год и долю в месяц от общей суммы операций;

WITH monthly_data AS
(SELECT DATE_FORMAT(date_new, '%Y-%m') AS ym, 
COUNT(id_check) AS total_operations_per_month,
SUM(sum_payment) AS total_payment_per_month
FROM transactions
GROUP BY ym
)
SELECT ym AS month, 
ROUND(total_operations_per_month / SUM(total_operations_per_month) OVER (), 2) AS operations_share, 
ROUND(total_payment_per_month / SUM(total_payment_per_month) OVER (), 2) as payment_share
FROM monthly_data
ORDER BY ym;

#6. вывести % соотношение M/F/NA в каждом месяце с их долей затрат;

WITH data AS 
(SELECT DATE_FORMAT(date_new, '%Y-%m') AS ym, c.gender AS gender, SUM(t.sum_payment) AS sum_pay
FROM customers c
JOIN transactions t
ON t.id_client = c.id_client
GROUP BY c.gender, ym
) 
SELECT ym, gender, sum_pay, ROUND(sum_pay / SUM(sum_pay) OVER (PARTITION BY ym), 2) * 100 AS payment_percent
FROM data
ORDER BY ym, gender;

#7. возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации, с параметрами сумма и количество операций за весь период, и поквартально - средние показатели и %.

WITH age AS
(SELECT c.id_client, 
CASE WHEN
c.AGE = NULL THEN "NA"
ELSE CONCAT(FLOOR(c.age / 10) * 10, '-', FLOOR(c.age / 10) * 10 + 9)
END as age_group
FROM customers c),
metrics AS (
SELECT 
t.id_client,
t.date_new,
t.sum_payment,
t.id_check
FROM transactions t
)
SELECT 
age.age_group,
QUARTER(m.date_new) AS q,
YEAR(m.date_new) AS y,
SUM(m.sum_payment) AS total_sum,
COUNT(m.id_check) AS total_operations,
ROUND(AVG(m.sum_payment), 2) AS avg_sum,
ROUND(COUNT(m.id_check) * 100.0 / SUM(COUNT(m.id_check)) OVER (PARTITION BY YEAR(m.date_new), QUARTER(m.date_new)), 2) AS ops_pct,
ROUND(SUM(m.sum_payment) * 100.0 / SUM(SUM(m.sum_payment)) OVER (PARTITION BY YEAR(m.date_new), QUARTER(m.date_new)), 2) AS sum_pct
FROM metrics m
JOIN age ON m.id_client = age.id_client
GROUP BY age.age_group, y, q
ORDER BY y, q, age.age_group;



