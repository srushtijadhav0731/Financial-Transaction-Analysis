-- select count(*) from accounts;

-- What is the total income across all accounts?
select ROUND(sum(ABS(t.amount)),2) as total_income 
from transactions t
join categories c
on c.category_id = t.category_id
where c.transaction_type = "Income";

-- 2. What is the total amount of expenses across all accounts?
select ROUND(sum(ABS(t.amount)),2) as total_income 
from transactions t
join categories c
on c.category_id = t.category_id
where c.transaction_type = "expense";

-- 3. What is the net savings (total income minus total expenses)?
SELECT
    ROUND(
        SUM(CASE
            WHEN c.transaction_type = 'Income'
            THEN ABS(t.amount)
            ELSE 0
        END)
        -
        SUM(CASE
            WHEN c.transaction_type = 'Expense'
            THEN ABS(t.amount)
            ELSE 0
        END),
    2) AS net_savings
FROM transactions t
JOIN categories c
    ON c.category_id = t.category_id;
    
--   4. What percentage of income is being saved (savings rate)?  
SELECT
    ROUND(
        (
            SUM(CASE
                WHEN c.transaction_type = 'Income'
                THEN ABS(t.amount)
                ELSE 0
            END)
            -
            SUM(CASE
                WHEN c.transaction_type = 'Expense'
                THEN ABS(t.amount)
                ELSE 0
            END)
        )
        /
        NULLIF(
            SUM(CASE
                WHEN c.transaction_type = 'Income'
                THEN ABS(t.amount)
                ELSE 0
            END),
            0
        ) * 100,
    2) AS savings_rate
FROM transactions t
JOIN categories c
    ON c.category_id = t.category_id;
 
--  5. What is the monthly cash flow (income vs expenses per month)?

SELECT
    DATE_FORMAT(t.transaction_date, '%Y-%m') AS month_wise,
    ROUND(SUM(CASE WHEN c.transaction_type = 'Income' THEN ABS(t.amount) ELSE 0 END), 2)
        AS income,
    ROUND(SUM(CASE WHEN c.transaction_type = 'Expense' THEN ABS(t.amount) ELSE 0 END), 2)
        AS expenses,
    ROUND(SUM(CASE WHEN c.transaction_type = 'Income' THEN ABS(t.amount) ELSE -ABS(t.amount) END), 2)
        AS net_cash_flow
FROM transactions t
JOIN categories c
    ON t.category_id = c.category_id
GROUP BY month_wise
ORDER BY month_wise
limit 12;

-- 6. How much income is coming from each income source/category?
SELECT
    c.category_name AS income_source,
    SUM(ABS(t.amount)) AS total_income
FROM transactions t
JOIN categories c
    ON c.category_id = t.category_id
WHERE c.transaction_type = 'Income'
GROUP BY income_source
ORDER BY total_income DESC
LIMIT 10;

-- 7. How much is being spent in each expense category?
SELECT
    c.category_name AS category,
    SUM(ABS(t.amount)) AS total_expense
FROM transactions t
JOIN categories c
    ON c.category_id = t.category_id
WHERE c.transaction_type = 'expense'
GROUP BY category
ORDER BY total_expense DESC
LIMIT 10;

-- 8. Which expense category has the highest total spending?

select c.category_name as category,SUM(ABS(t.amount)) AS total_expense
FROM transactions t
JOIN categories c
    ON c.category_id = t.category_id
WHERE c.transaction_type = 'expense'
GROUP BY category
ORDER BY total_expense DESC
LIMIT 1;

-- 9. How does actual spending compare to the budgeted amount for each category?

WITH monthly AS (
    SELECT
        c.category_name,
        DATE_FORMAT(t.transaction_date, '%Y-%m') AS month,
        SUM(ABS(t.amount)) AS spend
    FROM transactions t
    JOIN categories c
        ON c.category_id = t.category_id
    WHERE c.transaction_type = 'Expense'
    GROUP BY c.category_name, month
),

budget AS (
    SELECT
        category_name,
        ROUND(AVG(spend), 2) AS budget_amount
    FROM monthly
    GROUP BY category_name
    ),
    
    latest_month AS (
    SELECT MAX(month) AS m
    FROM monthly
),

actual AS (
    SELECT
        category_name,
        ROUND(spend, 2) AS actual_amount
    FROM monthly, latest_month
    WHERE monthly.month = latest_month.m
)

SELECT
    b.category_name AS category,
    b.budget_amount,
    COALESCE(a.actual_amount, 0) AS actual_amount,
    (COALESCE(a.actual_amount, 0) - b.budget_amount) AS variance
FROM budget b
LEFT JOIN actual a
    ON b.category_name = a.category_name
ORDER BY variance DESC
LIMIT 10;

-- 10. What is the average amount spent per day?
select ROUND(sum(ABS(t.amount)) * 1.0 / count(distinct t.transaction_date),2)
as avg_daily_spending
from transactions t 
JOIN categories c on t.category_id = c.category_id
where c.transaction_type = 'expense';

-- 11. What is the trend of total spending month by month?

SELECT
    DATE_FORMAT(t.transaction_date, '%Y-%m') AS month,
    SUM(ABS(t.amount)) AS total_spent
FROM transactions t
JOIN categories c
    ON t.category_id = c.category_id
WHERE c.transaction_type = 'Expense'
GROUP BY month
ORDER BY month
LIMIT 12;

-- 12. What is the running account balance after each transaction?
WITH top_account AS (
    SELECT account_id FROM transactions
    GROUP BY account_id ORDER BY COUNT(*) DESC LIMIT 1
)

SELECT
    t.transaction_id, t.transaction_date, t.amount,
    (a.opening_balance + SUM(t.amount) OVER (
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )) AS running_balance
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
WHERE t.account_id = (SELECT account_id FROM top_account)
ORDER BY t.transaction_id, t.transaction_date
LIMIT 10;

-- 13. Which expenses are recurring every month (subscriptions, bills, etc.)?
SELECT
    c.category_name AS category,
    count(distinct(date_format(t.transaction_date, '%Y-%m'))) AS months_active,
    SUM(ABS(t.amount)) AS total_spent,
    AVG(ABS(t.amount)) AS avg_spent
FROM transactions t
JOIN categories c ON c.category_id = t.category_id
WHERE c.transaction_type = 'Expense'
GROUP BY c.category_name
HAVING months_active >= 6
ORDER BY months_active DESC, total_spent DESC
limit 10;


-- 14. Is spending higher on weekends or on weekdays?

SELECT
    CASE WHEN dayofweek(t.transaction_date) IN (1,7) THEN 'weekend'
    ELSE 'Weekday' END as day_type,
    COUNT(*) as num_transactions,
    SUM(ABS(t.amount)) as total_spent,
    ROUND(AVG(ABS(t.amount)),2) as avg_spent
FROM transactions t
JOIN categories c ON c.category_id = t.category_id
WHERE c.transaction_type = 'Expense'
group by day_type
order by total_spent desc;

-- 15. Which are the top 10 largest transactions overall?
SELECT t.transaction_id, t.transaction_date, a.account_name, c.category_name,
    ABS(t.amount) as amount
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
join categories c ON c.category_id = t.category_id
ORDER BY amount DESC
limit 10;

-- 16. What is the current balance of each account?

SELECT
    a.account_id, a.account_name, a.account_type,
    a.opening_balance,
    (a.opening_balance + coalesce(sum(t.amount))) as current_balance
FROM accounts a
LEFT JOIN transactions t
ON a.account_id = t.account_id
group by a.account_id, a.account_name, a.account_type, a.opening_balance
ORDER BY current_balance desc
LIMIT 10;

-- 17. How much is income growing or shrinking month over month?

WITH monthly_income AS (
    SELECT date_format(t.transaction_date, '%Y-%m') AS month,
        SUM(ABS(t.amount)) as income
FROM transactions t
join categories c  ON t.category_id = c.category_id
WHERE c.transaction_type = "Income"
GROUP BY month)
SELECT month, income,
    (income-LAG(income) OVER (ORDER BY month)) * 100 /
    NULLIF(LAG(income) OVER (ORDER BY month),0) AS growth_rate_per
FROM monthly_income
ORDER BY month;

-- 18. How much are expenses growing or shrinking month over month?

WITH monthly_expense AS (
    SELECT date_format(t.transaction_date, '%Y-%m') AS month,
        SUM(ABS(t.amount)) as expense
FROM transactions t
join categories c  ON t.category_id = c.category_id
WHERE c.transaction_type = "expense"
GROUP BY month)
SELECT month, expense,
    (expense-LAG(expense) OVER (ORDER BY month)) * 100 /
    NULLIF(LAG(expense) OVER (ORDER BY month),0) AS growth_rate_per
FROM monthly_expense
ORDER BY month;

-- 19. What percentage does each category contribute to total spending?

WITH total AS (
    SELECT sum(abs(t.amount)) AS total_expense
    FROM transactions t
    JOIN categories c ON c.category_id = t.category_id
    WHERE c.transaction_type = 'Expense'
)
SELECT
    c.category_name AS category,
    SUM(ABS(t.amount)) AS category_expense,
    (SUM(ABS(t.amount)) * 100 / (SELECT total_expense FROM total)) AS pct_contributio -- clipped in image; likely pct_contribution
FROM transactions t
JOIN categories c ON c.category_id = t.category_id
WHERE c.transaction_type = 'Expense'
GROUP BY category
ORDER BY category_expense DESC
limit 10;

-- 20. What does the overall financial health dashboard look like (summary of key numbers)?

SELECT
    ROUND(SUM(CASE
        WHEN c.transaction_type = 'Income'
        THEN ABS(t.amount) ELSE 0
    END), 2) AS total_income,

    ROUND(SUM(CASE
        WHEN c.transaction_type = 'Expense'
        THEN ABS(t.amount) ELSE 0
    END), 2) AS total_expense,

    ROUND(
        SUM(CASE
            WHEN c.transaction_type = 'Income'
            THEN ABS(t.amount) ELSE 0
        END)
        -
        SUM(CASE
            WHEN c.transaction_type = 'Expense'
            THEN ABS(t.amount) ELSE 0
        END), 2
    ) AS net_savings,

    ROUND(
        (
            SUM(CASE
                WHEN c.transaction_type = 'Income'
                THEN ABS(t.amount) ELSE 0
            END)
            -
            SUM(CASE
                WHEN c.transaction_type = 'Expense'
                THEN ABS(t.amount) ELSE 0
            END)
        ) * 100.0
        /
        NULLIF(SUM(CASE
            WHEN c.transaction_type = 'Income'
            THEN ABS(t.amount) ELSE 0
        END), 0), 2
    ) AS savings_rate_percent,

    COUNT(DISTINCT t.transaction_id) AS total_transactions,

    COUNT(DISTINCT t.account_id) AS active_accounts

FROM transactions t
JOIN categories c
    ON t.category_id = c.category_id;