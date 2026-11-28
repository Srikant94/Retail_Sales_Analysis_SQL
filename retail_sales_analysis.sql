-- Retail Sales Analysis
-- SQL Server (T-SQL)
-- Data: 2,000 retail transactions, Jan 2022 - Dec 2023


-- ------------------------------------------------------------
-- Setup
-- ------------------------------------------------------------

create database Retail_Sales_Analysis;
go

use Retail_Sales_Analysis;
go

drop table if exists Retail_Sales;

create table Retail_Sales
(
	transactions_id   int primary key,
	sale_date         date,
	sale_time         time,
	customer_id       int,
	gender            varchar(10),
	age               int,
	category          varchar(50),
	quantity          int,         -- spelled 'quantiy' in the source csv, fixed the name here
	price_per_unit    float,
	cogs              float,       -- has decimals (e.g. 9.25), so float not int
	total_sale        float
);


-- ------------------------------------------------------------
-- Load
-- ------------------------------------------------------------

-- update the path before running
bulk insert Retail_Sales
from 'C:\path\to\SQL - Retail Sales Analysis_utf.csv'
with (
	firstrow = 2,              -- header row
	fieldterminator = ',',
	rowterminator = '\n',
	codepage = '65001'         -- utf-8
);

select count(*) from Retail_Sales;   -- 2000


-- ------------------------------------------------------------
-- Cleaning
-- ------------------------------------------------------------

-- quick null count per column
-- count(col) ignores nulls, so count(*) - count(col) = no. of nulls
select
	count(*) - count(transactions_id)  as transactions_id,
	count(*) - count(sale_date)        as sale_date,
	count(*) - count(sale_time)        as sale_time,
	count(*) - count(customer_id)      as customer_id,
	count(*) - count(gender)           as gender,
	count(*) - count(age)              as age,
	count(*) - count(category)         as category,
	count(*) - count(quantity)         as quantity,
	count(*) - count(price_per_unit)   as price_per_unit,
	count(*) - count(cogs)             as cogs,
	count(*) - count(total_sale)       as total_sale
from Retail_Sales;

-- age -> 10 nulls
-- quantity, price_per_unit, cogs, total_sale -> 3 nulls each (same 3 rows)

select *
from Retail_Sales
where transactions_id is null
	or sale_date is null
	or sale_time is null
	or customer_id is null
	or gender is null
	or age is null
	or category is null
	or quantity is null
	or price_per_unit is null
	or cogs is null
	or total_sale is null;   -- 13 rows

-- small number of rows, dropping them
delete from Retail_Sales
where transactions_id is null
	or sale_date is null
	or sale_time is null
	or customer_id is null
	or gender is null
	or age is null
	or category is null
	or quantity is null
	or price_per_unit is null
	or cogs is null
	or total_sale is null;

select count(*) from Retail_Sales;   -- 1987


-- ------------------------------------------------------------
-- Exploring the data
-- ------------------------------------------------------------

-- no. of transactions
select count(*) as total_transactions
from Retail_Sales;

-- unique customers
select count(distinct customer_id) as total_customers
from Retail_Sales;

-- categories
select distinct category
from Retail_Sales;

-- date range
select min(sale_date) as first_sale, max(sale_date) as last_sale
from Retail_Sales;


-- ------------------------------------------------------------
-- Business questions
-- ------------------------------------------------------------

-- Q1. All sales made on 2022-11-05

select *
from Retail_Sales
where sale_date = '2022-11-05';


-- Q2. Clothing transactions with quantity 4 or more in Nov 2022
-- note: month(sale_date) = 11 alone also picks up Nov 2023, so using a date range

select *
from Retail_Sales
where category = 'Clothing'
	and quantity >= 4
	and sale_date >= '2022-11-01'
	and sale_date <  '2022-12-01'
order by sale_date;


-- Q3. Total sales and orders by category

select
	category,
	count(*)                    as total_orders,
	sum(total_sale)             as total_sales,
	round(avg(total_sale), 2)   as avg_order_value
from Retail_Sales
group by category
order by total_sales desc;


-- Q4. Average age of customers buying from Beauty
-- age is int, so avg() would round down to a whole number without the cast

select
	round(avg(cast(age as decimal(5,2))), 2) as avg_age
from Retail_Sales
where category = 'Beauty';


-- Q5. Transactions where total sale > 1000

select *
from Retail_Sales
where total_sale > 1000
order by total_sale desc;


-- Q6. Transactions by gender in each category

select
	category,
	gender,
	count(*) as total_transactions
from Retail_Sales
group by category, gender
order by category, gender;


-- Q7. Average sale per month, and the best month of each year

select
	year(sale_date)              as sale_year,
	datename(month, sale_date)   as month_name,
	round(avg(total_sale), 0)    as avg_sale
from Retail_Sales
group by year(sale_date), month(sale_date), datename(month, sale_date)
order by sale_year, month(sale_date);

with monthly as
(
	select
		year(sale_date)              as sale_year,
		datename(month, sale_date)   as month_name,
		round(avg(total_sale), 0)    as avg_sale,
		rank() over (partition by year(sale_date) order by avg(total_sale) desc) as rnk
	from Retail_Sales
	group by year(sale_date), datename(month, sale_date)
)
select sale_year, month_name, avg_sale
from monthly
where rnk = 1;


-- Q8. Top 5 customers by total sales

select top 5
	customer_id,
	sum(total_sale) as total_sales
from Retail_Sales
group by customer_id
order by total_sales desc;


-- Q9. Number of unique customers in each category

select
	category,
	count(distinct customer_id) as unique_customers
from Retail_Sales
group by category;


-- Q10. Customers who bought from all three categories
-- (Q9 can be read this way too, so solved it separately)

with cust as
(
	select
		customer_id,
		count(distinct category) as category_count
	from Retail_Sales
	group by customer_id
)
select customer_id, category_count
from cust
where category_count = (select count(distinct category) from Retail_Sales)
order by customer_id;


-- Q11. Orders by shift
-- Morning < 12, Afternoon 12-17, Evening 18 onwards

with shifts as
(
	select
		*,
		case
			when datepart(hour, sale_time) < 12 then 'Morning'
			when datepart(hour, sale_time) between 12 and 17 then 'Afternoon'
			else 'Evening'
		end as shift
	from Retail_Sales
)
select
	shift,
	count(*)          as total_orders,
	sum(total_sale)   as total_sales
from shifts
group by shift
order by total_orders desc;
