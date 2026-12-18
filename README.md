Project Overview
A MySQL-based analysis of personal financial transactions across multiple accounts and categories. The project uses SQL to examine income, expenses, savings, cash flow, account balances and spending patterns through 20 business questions.
Tools & Technologies
- Database: MySQL
- Language: SQL
- Techniques: Joins, aggregate functions, CASE WHEN, CTEs, subqueries, window functions and date functions.
Database Tables
- transactions — transaction ID, date, amount, account ID and category ID.
- categories — category ID, category name and transaction type.
- accounts — account ID, account name, account type and opening balance.
- 
Analysis Highlights
The project explores:
- Total income, expenses, net savings and savings rate.
- Monthly cash flow and month-over-month income and expense changes.
- Income sources and highest-spending categories.
- Category spending compared with historical monthly averages.
- Daily, weekday and weekend spending patterns.
- Running balances, account balances and largest transactions.
- Expense categories appearing across multiple months.
- Overall financial summary metrics and account activity.
- 
Key Metrics
- Net Savings: Total income minus total expenses.
- Savings Rate: (Net Savings / Total Income) × 100.
- Net Cash Flow: Income minus expenses for a given month.
- Month-over-Month Change: Percentage change from the previous month, using LAG().
- 
SQL Concepts Demonstrated
INNER JOIN, LEFT JOIN, GROUP BY, HAVING, CASE WHEN, SUM(), COUNT(), AVG(), ROUND(), CTEs, subqueries, LAG(), window functions, date formatting and conditional aggregation.
